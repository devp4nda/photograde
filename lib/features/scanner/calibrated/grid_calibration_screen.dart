import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/models/entities.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_views.dart';
import '../../exams/application/exam_commands.dart';
import '../bordered/bordered_scanner_config.dart';
import '../omr/homography.dart';
import '../omr/omr_models.dart';
import '../shared/geometry.dart';
import 'grid_calibration_model.dart';

class GridCalibrationScreen extends ConsumerStatefulWidget {
  const GridCalibrationScreen({
    super.key,
    required this.examId,
    this.initialImagePath,
  });

  final String examId;
  final String? initialImagePath;

  @override
  ConsumerState<GridCalibrationScreen> createState() =>
      _GridCalibrationScreenState();
}

class _GridCalibrationScreenState extends ConsumerState<GridCalibrationScreen> {
  final ValueNotifier<List<List<Point2D>>> _quadsNotifier = ValueNotifier(
    const [],
  );

  String? _imagePath;
  bool _imageExists = false;
  double? _imageAspectRatio;
  String? _checkedImagePath;
  int _activeColumn = 0;
  bool _initialized = false;
  bool _initScheduled = false;
  bool _saving = false;

  @override
  void dispose() {
    _quadsNotifier.dispose();
    super.dispose();
  }

  Future<void> _updateImageMetadata(String? path) async {
    if (path == _checkedImagePath) return;
    _checkedImagePath = path;
    if (path == null) {
      if (mounted && (_imageExists || _imageAspectRatio != null)) {
        setState(() {
          _imageExists = false;
          _imageAspectRatio = null;
        });
      }
      return;
    }

    final file = File(path);
    final exists = await file.exists();
    if (!mounted || _checkedImagePath != path) return;
    if (!exists) {
      if (_imageExists || _imageAspectRatio != null) {
        setState(() {
          _imageExists = false;
          _imageAspectRatio = null;
        });
      }
      return;
    }

    double? aspect;
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    try {
      final bytes = await file.readAsBytes();
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width > 0 && descriptor.height > 0) {
        aspect = descriptor.width / descriptor.height;
      }
    } on Object catch (_) {
      aspect = null;
    } finally {
      descriptor?.dispose();
      buffer?.dispose();
    }

    if (!mounted || _checkedImagePath != path) return;
    setState(() {
      _imageExists = true;
      _imageAspectRatio = aspect;
    });
  }

  void _scheduleExamHydration(Exam exam) {
    if (_initialized || _initScheduled) return;
    _initScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _initialized) return;
      final existing = GridCalibrationSpec.tryParse(exam.calibrationJson);
      final initialQuads = existing != null
          ? existing.columns.map((c) => List<Point2D>.from(c.corners)).toList()
          : _defaultQuads(exam.sheetColumns);

      _quadsNotifier.value = initialQuads;
      setState(() {
        _initialized = true;
        _imagePath = widget.initialImagePath;
      });
      unawaited(_updateImageMetadata(_imagePath));
    });
  }

  Rect _computeContainRect(Size boxSize) {
    final aspect = _imageAspectRatio;
    if (aspect == null || aspect <= 0 || boxSize.height <= 0) {
      return Offset.zero & boxSize;
    }
    final boxAspect = boxSize.width / boxSize.height;
    if (boxAspect > aspect) {
      final drawH = boxSize.height;
      final drawW = drawH * aspect;
      return Rect.fromLTWH((boxSize.width - drawW) / 2, 0, drawW, drawH);
    }
    final drawW = boxSize.width;
    final drawH = drawW / aspect;
    return Rect.fromLTWH(0, (boxSize.height - drawH) / 2, drawW, drawH);
  }

  @override
  Widget build(BuildContext context) {
    final examAsync = ref.watch(examDetailProvider(widget.examId));
    final cs = Theme.of(context).colorScheme;

    return NyAsyncScaffold<Exam>(
      value: examAsync,
      title: 'Calibrate Grid',
      notFoundMessage: 'Exam not found.',
      onRetry: () => ref.invalidate(examDetailProvider(widget.examId)),
      builder: (exam) {
        if (!_initialized) {
          _scheduleExamHydration(exam);
          return Scaffold(
            headers: [NyHeaderBar(title: 'Calibrate Sheet Grid', showBack: true)],
            child: const NyLoadingView(),
          );
        }

        final colCount = _quadsNotifier.value.length;
        return Scaffold(
          headers: [
            NyHeaderBar(
              title: 'Calibrate Sheet Grid',
              subtitle:
                  '${exam.rowsPerColumn} rows × ${exam.choiceCount} choices • ${exam.title}',
              showBack: true,
              trailing: [
                OutlineButton(
                  size: ButtonSize.small,
                  onPressed: _pickSamplePhoto,
                  leading: const Icon(LucideIcons.image, size: 15),
                  child: const Text('Sample'),
                ),
              ],
            ),
          ],
          footers: [
            NyBottomActionBar(
              child: SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  onPressed: _saving ? null : () => _saveCalibration(exam),
                  leading: _saving
                      ? const CircularProgressIndicator(size: 16)
                      : const Icon(LucideIcons.check, size: 16),
                  child: const Text('Save Grid Calibration'),
                ),
              ),
            ),
          ],
          child: Column(
            children: [
              Container(
                width: double.infinity,
                color: cs.background,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Drag the 4 corner handles over each column box. Saved once for all papers in "${exam.title}".',
                      style: TextStyle(fontSize: 12, color: cs.mutedForeground),
                    ),
                    const SizedBox(height: 8),
                    NySegmentedBar<int>(
                      value: _activeColumn,
                      scrollable: true,
                      onChanged: (i) => setState(() => _activeColumn = i),
                      items: [
                        for (var i = 0; i < colCount; i++)
                          (value: i, label: 'Column ${i + 1}', icon: null),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: _imagePath == null || !_imageExists
                    ? EmptyStateView(
                        icon: LucideIcons.grid3x3,
                        title: 'Select a sample paper photo',
                        message:
                            'Pick one photo of your pre-printed answer sheet so you can align the column boxes over it.',
                        actionLabel: 'Pick Sample Photo',
                        onAction: _pickSamplePhoto,
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final imageRect = _computeContainRect(
                            constraints.biggest,
                          );
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              Container(
                                color: AppHudColors.canvas,
                                child: Image.file(
                                  File(_imagePath!),
                                  fit: BoxFit.contain,
                                ),
                              ),
                              CustomPaint(
                                painter: _CalibrationPainter(
                                  quadsListenable: _quadsNotifier,
                                  activeIndex: _activeColumn,
                                  imageRect: imageRect,
                                  rowsPerColumn: exam.rowsPerColumn,
                                  choiceCount: exam.choiceCount,
                                ),
                              ),
                              ValueListenableBuilder<List<List<Point2D>>>(
                                valueListenable: _quadsNotifier,
                                builder: (context, quads, _) {
                                  if (_activeColumn >= quads.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Stack(
                                    children: [
                                      for (
                                        var cornerIdx = 0;
                                        cornerIdx < 4;
                                        cornerIdx++
                                      )
                                        _buildHandle(
                                          imageRect: imageRect,
                                          quads: quads,
                                          cornerIdx: cornerIdx,
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHandle({
    required Rect imageRect,
    required List<List<Point2D>> quads,
    required int cornerIdx,
  }) {
    final pt = quads[_activeColumn][cornerIdx];
    const handleSize = 28.0;
    final left = imageRect.left + pt.x * imageRect.width - handleSize / 2;
    final top = imageRect.top + pt.y * imageRect.height - handleSize / 2;

    return Positioned(
      left: left,
      top: top,
      child: Semantics(
        label: 'Corner handle ${cornerIdx + 1} for column ${_activeColumn + 1}',
        child: GestureDetector(
          onPanUpdate: (details) {
            if (imageRect.width <= 1 || imageRect.height <= 1) return;
            final dx = details.delta.dx / imageRect.width;
            final dy = details.delta.dy / imageRect.height;
            final currentQuads = _quadsNotifier.value;
            final updatedQuads = [
              for (var c = 0; c < currentQuads.length; c++)
                if (c == _activeColumn)
                  [
                    for (var k = 0; k < 4; k++)
                      if (k == cornerIdx)
                        Point2D(
                          (currentQuads[c][k].x + dx).clamp(0.02, 0.98),
                          (currentQuads[c][k].y + dy).clamp(0.02, 0.98),
                        )
                      else
                        currentQuads[c][k],
                  ]
                else
                  currentQuads[c],
            ];
            _quadsNotifier.value = updatedQuads;
          },
          child: Container(
            width: handleSize,
            height: handleSize,
            decoration: BoxDecoration(
              color: AppTheme.success(context),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
          ),
        ),
      ),
    );
  }

  List<List<Point2D>> _defaultQuads(int cols) {
    final count = cols.clamp(1, 6);
    const margin = 0.06;
    const gap = 0.03;
    final totalW = 1.0 - margin * 2 - gap * (count - 1);
    final colW = totalW / count;
    return List.generate(count, (i) {
      final x0 = margin + i * (colW + gap);
      final x1 = x0 + colW;
      return [
        Point2D(x0, 0.22),
        Point2D(x1, 0.22),
        Point2D(x1, 0.78),
        Point2D(x0, 0.78),
      ];
    });
  }

  Future<void> _pickSamplePhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 95,
    );
    if (picked != null && mounted) {
      setState(() {
        _imagePath = picked.path;
        _imageExists = false;
        _imageAspectRatio = null;
        _checkedImagePath = null;
      });
      await _updateImageMetadata(picked.path);
    }
  }

  Future<void> _saveCalibration(Exam exam) async {
    final quads = _quadsNotifier.value;
    for (var i = 0; i < quads.length; i++) {
      if (!Quad2D(quads[i]).isConvex) {
        showNyToast(
          context,
          'Column ${i + 1} corners cross over. Drag handles into a valid box shape before saving.',
          isDestructive: true,
        );
        return;
      }
    }

    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(examCommandsProvider);
    setState(() => _saving = true);
    try {
      final spec = GridCalibrationSpec(
        columns: [for (final q in quads) CalibratedColumnQuad(corners: q)],
        rowsPerColumn: exam.rowsPerColumn,
        choiceCount: exam.choiceCount,
      );
      await commands.updateCalibration(
        exam: exam,
        calibrationJson: spec.toJsonString(),
      );
      if (!mounted) return;
      showNyToast(context, 'Grid calibration saved');
      context.pop(true);
    } on Object catch (e) {
      if (mounted) {
        showNyToast(
          context,
          'Could not save calibration: ${userFriendlyError(e)}',
          isDestructive: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _CalibrationPainter extends CustomPainter {
  _CalibrationPainter({
    required this.quadsListenable,
    required this.activeIndex,
    required this.imageRect,
    required this.rowsPerColumn,
    required this.choiceCount,
  }) : super(repaint: quadsListenable);

  final ValueListenable<List<List<Point2D>>> quadsListenable;
  final int activeIndex;
  final Rect imageRect;
  final int rowsPerColumn;
  final int choiceCount;

  @override
  void paint(Canvas canvas, Size size) {
    final quads = quadsListenable.value;
    final left = imageRect.left;
    final top = imageRect.top;
    final w = imageRect.width;
    final h = imageRect.height;

    for (var i = 0; i < quads.length; i++) {
      final q = quads[i];
      if (q.length != 4) continue;
      final isActive = i == activeIndex;
      final isValidConvex = Quad2D(q).isConvex;
      final paint = Paint()
        ..color = isActive
            ? (isValidConvex ? AppHudColors.lockedGreen : AppHudColors.dangerRed)
            : Colors.white.withValues(alpha: 0.54)
        ..strokeWidth = isActive ? 2.5 : 1.5
        ..style = PaintingStyle.stroke;

      final path = Path()
        ..moveTo(left + q[0].x * w, top + q[0].y * h)
        ..lineTo(left + q[1].x * w, top + q[1].y * h)
        ..lineTo(left + q[2].x * w, top + q[2].y * h)
        ..lineTo(left + q[3].x * w, top + q[3].y * h)
        ..close();
      canvas.drawPath(path, paint);

      if (isActive && isValidConvex) {
        _paintSamplePreviewDots(canvas, q, left, top, w, h);
      }
    }
  }

  void _paintSamplePreviewDots(
    Canvas canvas,
    List<Point2D> q,
    double left,
    double top,
    double w,
    double h,
  ) {
    try {
      final hom = ProjectiveHomography.fromUnitSquare(q);
      const layout = ColumnGridLayoutConfig();
      final du = layout.defaultDuSpan / math.max(1, choiceCount - 1);
      final dv = layout.defaultDvSpan / math.max(1, rowsPerColumn - 1);
      final dotPaint = Paint()
        ..color = AppHudColors.lockedGreen.withValues(alpha: 0.55)
        ..style = PaintingStyle.fill;

      for (var r = 0; r < rowsPerColumn; r++) {
        final v = layout.defaultV0 + r * dv;
        for (var c = 0; c < choiceCount; c++) {
          final u = layout.defaultU0 + c * du;
          final pt = hom.transform(u, v);
          canvas.drawCircle(
            Offset(left + pt.x * w, top + pt.y * h),
            1.8,
            dotPaint,
          );
        }
      }
    } on DegenerateHomographyException catch (_) {}
  }

  @override
  bool shouldRepaint(covariant _CalibrationPainter oldDelegate) =>
      oldDelegate.activeIndex != activeIndex ||
      oldDelegate.imageRect != imageRect ||
      oldDelegate.rowsPerColumn != rowsPerColumn ||
      oldDelegate.choiceCount != choiceCount ||
      oldDelegate.quadsListenable != quadsListenable;
}

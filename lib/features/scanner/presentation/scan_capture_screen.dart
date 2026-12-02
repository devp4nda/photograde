import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../core/models/entities.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_views.dart';
import '../../exams/application/exam_commands.dart';
import '../application/camera_stream_controller.dart';
import '../application/scan_batch_service.dart';
import 'widgets/camera_layer.dart';
import 'widgets/scanner_capture_dock.dart';
import 'widgets/scanner_top_hud.dart';
import 'widgets/sheet_mode_picker_sheet.dart';

class ScanCaptureScreen extends ConsumerStatefulWidget {
  const ScanCaptureScreen({super.key, required this.examId});

  final String examId;

  @override
  ConsumerState<ScanCaptureScreen> createState() => _ScanCaptureScreenState();
}

class _ScanCaptureScreenState extends ConsumerState<ScanCaptureScreen>
    with WidgetsBindingObserver {
  late final CameraStreamController _cameraCtrl;
  String? _scanError;

  @override
  void initState() {
    super.initState();
    _cameraCtrl = CameraStreamController(
      onAutoCaptureTriggered: (exam, answerKey) =>
          unawaited(_capturePhoto(exam, answerKey)),
    );
    WidgetsBinding.instance.addObserver(this);
    unawaited(_cameraCtrl.initCamera());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _cameraCtrl.handleLifecycleState(state);
  }

  @override
  Widget build(BuildContext context) {
    final examAsync = ref.watch(examDetailProvider(widget.examId));
    final keyAsync = ref.watch(examAnswerKeyProvider(widget.examId));

    return Scaffold(
      backgroundColor: AppHudColors.canvas,
      child: examAsync.when(
        loading: () => const NyLoadingView(),
        error: (err, _) => Scaffold(
          headers: const [NyHeaderBar(title: 'Scan Paper', showBack: true)],
          child: ErrorStateView(message: err.toString()),
        ),
        data: (exam) {
          if (exam == null) {
            return const Scaffold(
              headers: [NyHeaderBar(title: 'Scan Paper', showBack: true)],
              child: ErrorStateView(message: 'Exam not found.'),
            );
          }

          return keyAsync.when(
            loading: () => const NyLoadingView(),
            error: (err, _) => Scaffold(
              headers: const [NyHeaderBar(title: 'Scan Paper', showBack: true)],
              child: ErrorStateView(message: err.toString()),
            ),
            data: (answerKey) {
              if (answerKey.isEmpty) {
                return Scaffold(
                  headers: [NyHeaderBar(title: exam.title, showBack: true)],
                  child: EmptyStateView(
                    icon: LucideIcons.keyRound,
                    title: 'Answer key required first',
                    message:
                        'Upload or enter the answer key before scanning student papers.',
                    actionLabel: 'Set Up Answer Key',
                    onAction: () =>
                        context.pushReplacement(AppRoutes.answerKey(exam.id)),
                  ),
                );
              }

              _cameraCtrl.updateExamContext(exam: exam, answerKey: answerKey);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _cameraCtrl.syncLiveStream();
              });

              return ListenableBuilder(
                listenable: _cameraCtrl,
                builder: (context, _) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraLayer(
                        exam: exam,
                        permissionDenied: _cameraCtrl.permissionDenied,
                        cameraError: _cameraCtrl.cameraError,
                        cameraReady: _cameraCtrl.cameraReady,
                        cameraController: _cameraCtrl.cameraController,
                        liveAnalysisListenable: _cameraCtrl.liveAnalysis,
                      ),
                      ScannerTopHud(
                        exam: exam,
                        processing: _cameraCtrl.processing,
                        cameraReady: _cameraCtrl.cameraReady,
                        torchOn: _cameraCtrl.torchOn,
                        liveAnalysisListenable: _cameraCtrl.liveAnalysis,
                        steadyFramesListenable: _cameraCtrl.steadyFrames,
                        autoCaptureListenable: _cameraCtrl.autoCaptureEnabled,
                        onBack: () {
                          final router = GoRouter.maybeOf(context);
                          if (router != null && router.canPop()) {
                            router.pop();
                          } else {
                            unawaited(Navigator.of(context).maybePop());
                          }
                        },
                        onOpenModePicker: () => _showSheetModePicker(exam),
                        onToggleTorch: _toggleTorch,
                      ),
                      if (_scanError != null)
                        Positioned(
                          bottom: 126,
                          left: 14,
                          right: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppHudColors.errorBanner,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppHudColors.errorBannerBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  LucideIcons.triangleAlert,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _scanError!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Clickable(
                                  onPressed: () =>
                                      setState(() => _scanError = null),
                                  mouseCursor: const WidgetStatePropertyAll(
                                    SystemMouseCursors.click,
                                  ),
                                  child: const Icon(
                                    LucideIcons.x,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_cameraCtrl.processing)
                        Container(
                          color: AppHudColors.processingScrim,
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(
                                  size: 28,
                                  color: Colors.white,
                                ),
                                SizedBox(height: 14),
                                Text(
                                  'Reading answer sheet offline...',
                                  style: TextStyle(
                                    color: AppHudColors.foreground,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ScannerCaptureDock(
                        sheetMode: exam.sheetMode,
                        cameraReady: _cameraCtrl.cameraReady,
                        processing: _cameraCtrl.processing,
                        liveAnalysisListenable: _cameraCtrl.liveAnalysis,
                        autoCaptureListenable: _cameraCtrl.autoCaptureEnabled,
                        onPickFromGallery: () =>
                            _pickFromGallery(exam, answerKey),
                        onCapturePhoto: () => _capturePhoto(exam, answerKey),
                        onAutoCaptureChanged:
                            _cameraCtrl.setAutoCaptureEnabled,
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _toggleTorch() async {
    final ok = await _cameraCtrl.toggleTorch();
    if (!ok && mounted) {
      showNyToast(
        context,
        'Flashlight is unavailable on this camera.',
        isDestructive: true,
      );
    }
  }

  Future<void> _capturePhoto(Exam exam, List<AnswerKeyItem> answerKey) async {
    if (!_cameraCtrl.cameraReady || _cameraCtrl.processing) return;
    _cameraCtrl.setProcessing(true);
    setState(() => _scanError = null);

    try {
      final shot = await _cameraCtrl.takePictureBytes();
      if (shot == null) return;
      await _processBatch(
        exam: exam,
        answerKey: answerKey,
        files: [shot],
      );
    } on Object catch (e) {
      if (mounted) {
        setState(() => _scanError = e.toString());
      }
    } finally {
      _cameraCtrl.setProcessing(false);
      if (mounted) {
        _cameraCtrl.syncLiveStream();
      }
    }
  }

  Future<void> _pickFromGallery(
    Exam exam,
    List<AnswerKeyItem> answerKey,
  ) async {
    if (_cameraCtrl.processing) return;
    _cameraCtrl.setProcessing(true);
    setState(() => _scanError = null);

    try {
      await _cameraCtrl.stopImageStreamSafe();
      final picker = ImagePicker();
      final picked = await picker.pickMultiImage(imageQuality: 95);
      if (picked.isEmpty) return;

      final payload = <({Uint8List bytes, String sourceName})>[];
      for (final xfile in picked) {
        payload.add((
          bytes: await xfile.readAsBytes(),
          sourceName: xfile.name,
        ));
      }

      await _processBatch(
        exam: exam,
        answerKey: answerKey,
        files: payload,
      );
    } on Object catch (e) {
      if (mounted) {
        setState(() => _scanError = e.toString());
      }
    } finally {
      _cameraCtrl.setProcessing(false);
      if (mounted) {
        _cameraCtrl.syncLiveStream();
      }
    }
  }

  Future<void> _processBatch({
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<({Uint8List bytes, String sourceName})> files,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final result = await ScanBatchService.processBatch(
      exam: exam,
      answerKey: answerKey,
      files: files,
      onCalibrateNeeded: (activeExam, samplePath) async {
        if (!mounted) return null;
        final saved = await context.push<bool>(
          AppRoutes.calibrate(activeExam.id, imagePath: samplePath),
        );
        if (saved != true || !mounted) return null;
        return await container.refresh(
              examDetailProvider(activeExam.id).future,
            ) ??
            activeExam;
      },
    );

    if (result == null || !mounted) return;

    if (result.autoSwitchedMode != null) {
      showNyToast(
        context,
        'Auto-detected ${result.autoSwitchedMode!.displayName} layout for this paper.',
      );
    }

    if (result.failures.isNotEmpty) {
      showNyToast(
        context,
        '${result.failures.length} photo(s) skipped: ${result.failures.first}',
        isDestructive: true,
      );
    }

    container.read(activeScanReviewQueueProvider.notifier).setQueue(
      result.queue,
    );
    context.pushReplacement(
      AppRoutes.review(result.queue.examId),
      extra: result.queue,
    );
  }

  Future<void> _showSheetModePicker(Exam exam) async {
    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(examCommandsProvider);
    final picked = await showSheetModePickerSheet(context: context, exam: exam);

    if (picked == null || picked == exam.sheetMode) return;
    await commands.updateSheetMode(exam: exam, sheetMode: picked);
    if (!mounted) return;
    setState(() => _scanError = null);
    _cameraCtrl.clearTelemetry();
    showNyToast(context, 'Switched mode to ${picked.displayName}');
  }
}

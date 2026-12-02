import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/models/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../bordered/live_frame_analyzer.dart';
import 'live_scanner_overlay_painter.dart';

/// Camera viewfinder preview layer handling permission denied and camera error states.
class CameraLayer extends StatelessWidget {
  const CameraLayer({
    super.key,
    required this.exam,
    required this.permissionDenied,
    required this.cameraError,
    required this.cameraReady,
    required this.cameraController,
    required this.liveAnalysisListenable,
  });

  final Exam exam;
  final bool permissionDenied;
  final String? cameraError;
  final bool cameraReady;
  final CameraController? cameraController;
  final ValueListenable<LivePreviewAnalysis?> liveAnalysisListenable;

  @override
  Widget build(BuildContext context) {
    if (permissionDenied) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                LucideIcons.camera,
                color: AppHudColors.mutedForeground,
                size: 40,
              ),
              const SizedBox(height: 12),
              const Text(
                'Camera permission is needed to scan papers live. You can still upload saved photos from Gallery below.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppHudColors.foreground,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              const PrimaryButton(
                onPressed: openAppSettings,
                child: Text('Open App Settings'),
              ),
            ],
          ),
        ),
      );
    }

    if (cameraError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            cameraError!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppHudColors.mutedForeground,
              fontSize: 13,
            ),
          ),
        ),
      );
    }

    final controller = cameraController;
    if (!cameraReady || controller == null) {
      return const Center(
        child: CircularProgressIndicator(size: 26, color: Colors.white),
      );
    }

    return Center(
      child: CameraPreview(
        controller,
        child: IgnorePointer(
          child: ValueListenableBuilder<LivePreviewAnalysis?>(
            valueListenable: liveAnalysisListenable,
            builder: (_, rawAnalysis, _) {
              final analysis = exam.sheetMode == SheetMode.borderedColumns
                  ? rawAnalysis
                  : null;
              return CustomPaint(
                painter: LiveScannerOverlayPainter(
                  mode: exam.sheetMode,
                  analysis: analysis,
                  expectedColumns: exam.sheetColumns,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

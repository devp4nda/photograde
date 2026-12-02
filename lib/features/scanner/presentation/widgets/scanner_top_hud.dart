import 'package:flutter/foundation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/models/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';
import '../../application/camera_stream_controller.dart';
import '../../bordered/live_frame_analyzer.dart';

/// Top floating matte HUD with back button, mode switcher, flash toggle, and 4-gate telemetry.
class ScannerTopHud extends StatelessWidget {
  const ScannerTopHud({
    super.key,
    required this.exam,
    required this.processing,
    required this.cameraReady,
    required this.torchOn,
    required this.liveAnalysisListenable,
    required this.steadyFramesListenable,
    required this.autoCaptureListenable,
    required this.onBack,
    required this.onOpenModePicker,
    required this.onToggleTorch,
  });

  final Exam exam;
  final bool processing;
  final bool cameraReady;
  final bool torchOn;
  final ValueListenable<LivePreviewAnalysis?> liveAnalysisListenable;
  final ValueListenable<int> steadyFramesListenable;
  final ValueListenable<bool> autoCaptureListenable;
  final VoidCallback onBack;
  final VoidCallback onOpenModePicker;
  final VoidCallback onToggleTorch;

  @override
  Widget build(BuildContext context) {
    final isBordered = exam.sheetMode == SheetMode.borderedColumns;
    final defaultGuideText = switch (exam.sheetMode) {
      SheetMode.borderedColumns =>
        'Fit all ${exam.sheetColumns} bordered answer columns cleanly inside the frame',
      SheetMode.omr =>
        'Align all 4 black corner squares inside the frame (${exam.omrTemplateType.displayName})',
      SheetMode.calibratedGrid =>
        exam.calibrationJson == null
            ? 'Take or pick 1 sample photo to calibrate your grid'
            : 'Align sheet consistently with your saved grid calibration',
      SheetMode.freeSheetOcr =>
        'Keep handwritten "1. A, 2. B..." lines sharp and well-lit',
    };

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _HudIconButton(
                    icon: LucideIcons.chevronLeft,
                    tooltip: 'Back',
                    onTap: onBack,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: 'Change sheet mode: ${exam.sheetSummaryLabel}',
                      child: Clickable(
                        onPressed: processing ? null : onOpenModePicker,
                        mouseCursor: const WidgetStatePropertyAll(
                          SystemMouseCursors.click,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppHudColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppHudColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                LucideIcons.grid3x3,
                                size: 14,
                                color: AppHudColors.lockedGreen,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  exam.sheetSummaryLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppHudColors.foreground,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                LucideIcons.chevronDown,
                                size: 14,
                                color: AppHudColors.mutedForeground,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _HudIconButton(
                    icon: torchOn ? LucideIcons.zap : LucideIcons.zapOff,
                    tooltip: torchOn ? 'Turn flash off' : 'Turn flash on',
                    active: torchOn,
                    onTap: cameraReady ? onToggleTorch : null,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListenableBuilder(
                listenable: Listenable.merge([
                  liveAnalysisListenable,
                  steadyFramesListenable,
                  autoCaptureListenable,
                ]),
                builder: (_, _) {
                  final analysis =
                      isBordered ? liveAnalysisListenable.value : null;
                  final locked = analysis?.isReadyToCapture == true;
                  final steadyFrames = steadyFramesListenable.value;
                  final autoCaptureEnabled = autoCaptureListenable.value;

                  final bannerText =
                      analysis != null ? analysis.guidance : defaultGuideText;
                  final bannerAccent = analysis == null
                      ? AppHudColors.foreground
                      : (locked
                            ? AppHudColors.lockedGreen
                            : (analysis.detectedColumns > 0
                                  ? AppHudColors.warningAmber
                                  : AppHudColors.foreground));

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppHudColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: locked
                            ? AppHudColors.lockedGreenBorder
                            : AppHudColors.subtleBorder,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (analysis != null) ...[
                              Icon(
                                locked ? LucideIcons.check : LucideIcons.scan,
                                size: 14,
                                color: bannerAccent,
                              ),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: Text(
                                bannerText,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: bannerAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (analysis != null) ...[
                          const SizedBox(height: 7),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _TelemetryPill(
                                label:
                                    'COLS ${analysis.detectedColumns}/${analysis.expectedColumns}',
                                passed:
                                    analysis.detectedColumns >=
                                        analysis.expectedColumns &&
                                    analysis.isWellFramed,
                              ),
                              const SizedBox(width: 5),
                              _TelemetryPill(
                                label: 'FLAT',
                                passed: analysis.isFlat,
                              ),
                              const SizedBox(width: 5),
                              _TelemetryPill(
                                label: 'SHARP',
                                passed: analysis.isSharp,
                              ),
                              const SizedBox(width: 5),
                              _TelemetryPill(
                                label: 'LIGHT',
                                passed: analysis.isEvenlyLit,
                              ),
                            ],
                          ),
                        ],
                        if (isBordered &&
                            autoCaptureEnabled &&
                            steadyFrames > 0) ...[
                          const SizedBox(height: 7),
                          NyProgressBar(
                            height: 4,
                            value:
                                (steadyFrames /
                                        CameraStreamController
                                            .requiredSteadyFrames)
                                    .clamp(0.0, 1.0),
                            color: AppHudColors.lockedGreen,
                            trackColor: AppHudColors.track,
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HudIconButton extends StatelessWidget {
  const _HudIconButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      tooltip: TooltipContainer(child: Text(tooltip)).call,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Clickable(
          onPressed: onTap,
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: active ? AppHudColors.foreground : AppHudColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppHudColors.border),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 17,
              color: active ? AppHudColors.canvas : AppHudColors.foreground,
            ),
          ),
        ),
      ),
    );
  }
}

class _TelemetryPill extends StatelessWidget {
  const _TelemetryPill({
    required this.label,
    required this.passed,
  });

  final String label;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    final fg = passed ? AppHudColors.lockedGreen : AppHudColors.warningAmber;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: fg.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: AppTheme.tabular(
          TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}

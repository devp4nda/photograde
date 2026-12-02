import 'package:flutter/foundation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../bordered/live_frame_analyzer.dart';

/// Bottom dock with Gallery upload, Center Shutter button, and Auto/Manual switch.
class ScannerCaptureDock extends StatelessWidget {
  const ScannerCaptureDock({
    super.key,
    required this.sheetMode,
    required this.cameraReady,
    required this.processing,
    required this.liveAnalysisListenable,
    required this.autoCaptureListenable,
    required this.onPickFromGallery,
    required this.onCapturePhoto,
    required this.onAutoCaptureChanged,
  });

  final SheetMode sheetMode;
  final bool cameraReady;
  final bool processing;
  final ValueListenable<LivePreviewAnalysis?> liveAnalysisListenable;
  final ValueListenable<bool> autoCaptureListenable;
  final VoidCallback onPickFromGallery;
  final VoidCallback onCapturePhoto;
  final ValueChanged<bool> onAutoCaptureChanged;

  @override
  Widget build(BuildContext context) {
    final isBordered = sheetMode == SheetMode.borderedColumns;

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: const BoxDecoration(
          color: AppHudColors.dock,
          border: Border(top: BorderSide(color: AppHudColors.dockBorder)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: ListenableBuilder(
              listenable: Listenable.merge([
                liveAnalysisListenable,
                autoCaptureListenable,
              ]),
              builder: (_, _) {
                final analysis =
                    isBordered ? liveAnalysisListenable.value : null;
                final locked = analysis?.isReadyToCapture == true;
                final autoCaptureEnabled = autoCaptureListenable.value;

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Upload from gallery',
                      child: Clickable(
                        onPressed: processing ? null : onPickFromGallery,
                        mouseCursor: const WidgetStatePropertyAll(
                          SystemMouseCursors.click,
                        ),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 13),
                          decoration: BoxDecoration(
                            color: AppHudColors.pillSurface,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: AppHudColors.border),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.image,
                                size: 16,
                                color: AppHudColors.foreground,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Gallery',
                                style: TextStyle(
                                  color: AppHudColors.foreground,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Capture paper photo',
                      child: Clickable(
                        onPressed: (!cameraReady || processing)
                            ? null
                            : onCapturePhoto,
                        mouseCursor: const WidgetStatePropertyAll(
                          SystemMouseCursors.click,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: locked
                                  ? AppHudColors.lockedGreen
                                  : AppHudColors.foreground,
                              width: 3.5,
                            ),
                          ),
                          padding: const EdgeInsets.all(5),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: cameraReady
                                  ? (locked
                                        ? AppHudColors.lockedGreen
                                        : AppHudColors.foreground)
                                  : AppHudColors.disabledShutter,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (isBordered)
                      Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppHudColors.pillSurface,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: autoCaptureEnabled
                                ? AppHudColors.lockedGreenBorder
                                : AppHudColors.track,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              autoCaptureEnabled ? 'Auto' : 'Manual',
                              style: TextStyle(
                                color: autoCaptureEnabled
                                    ? AppHudColors.lockedGreen
                                    : AppHudColors.mutedForeground,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Switch(
                              value: autoCaptureEnabled,
                              onChanged: processing
                                  ? null
                                  : onAutoCaptureChanged,
                            ),
                          ],
                        ),
                      )
                    else
                      const SizedBox(width: 96),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

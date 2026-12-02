import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../scanner/omr/omr_models.dart';

/// Compact pinch-to-zoom sheet preview with toggleable OMR bubble markers.
class SheetPreviewHeader extends StatelessWidget {
  const SheetPreviewHeader({
    super.key,
    required this.imagePath,
    required this.decodedImage,
    required this.scanResult,
    required this.responses,
    required this.keyByQ,
    required this.showOverlayMarkers,
    required this.onToggleOverlayMarkers,
  });

  final String imagePath;
  final ui.Image? decodedImage;
  final OmrScanResult? scanResult;
  final List<GradedResponse> responses;
  final Map<int, AnswerKeyItem> keyByQ;
  final bool showOverlayMarkers;
  final VoidCallback onToggleOverlayMarkers;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 156,
      width: double.infinity,
      child: Container(
        color: AppHudColors.previewBackdrop,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (decodedImage != null)
                    RawImage(image: decodedImage, fit: BoxFit.contain)
                  else
                    Image.file(
                      File(imagePath),
                      fit: BoxFit.contain,
                      cacheHeight: 480,
                    ),
                  if (scanResult != null && showOverlayMarkers)
                    CustomPaint(
                      painter: _OverlayMarkersPainter(
                        scanResult: scanResult!,
                        responses: responses,
                        keyByQ: keyByQ,
                      ),
                    ),
                ],
              ),
            ),
            if (scanResult != null)
              Positioned(
                right: 8,
                bottom: 8,
                child: Semantics(
                  button: true,
                  label: showOverlayMarkers ? 'Hide Markers' : 'Show Markers',
                  child: Clickable(
                    onPressed: onToggleOverlayMarkers,
                    mouseCursor: const WidgetStatePropertyAll(
                      SystemMouseCursors.click,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppHudColors.markerToggleBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppHudColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            showOverlayMarkers
                                ? LucideIcons.eyeOff
                                : LucideIcons.eye,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            showOverlayMarkers
                                ? 'Hide Markers'
                                : 'Show Markers',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OverlayMarkersPainter extends CustomPainter {
  _OverlayMarkersPainter({
    required this.scanResult,
    required this.responses,
    required this.keyByQ,
  });

  final OmrScanResult scanResult;
  final List<GradedResponse> responses;
  final Map<int, AnswerKeyItem> keyByQ;

  @override
  void paint(Canvas canvas, Size size) {
    final imgAspect = scanResult.imageWidth / scanResult.imageHeight;
    final boxAspect = size.width / size.height;

    double drawW;
    double drawH;
    double offX;
    double offY;
    if (boxAspect > imgAspect) {
      drawH = size.height;
      drawW = drawH * imgAspect;
      offX = (size.width - drawW) / 2;
      offY = 0;
    } else {
      drawW = size.width;
      drawH = drawW / imgAspect;
      offX = 0;
      offY = (size.height - drawH) / 2;
    }

    final respByQ = {for (final r in responses) r.questionNumber: r};

    for (final item in scanResult.items) {
      final resp = respByQ[item.questionNumber];
      final choice = resp?.finalChoice ?? item.detectedChoice;
      final keyChoice = keyByQ[item.questionNumber]?.correctChoice;
      final flagged =
          (resp?.status.needsReview ?? false) &&
          !(resp?.manuallyOverridden ?? false);

      final targetChoice = choice ?? keyChoice;
      if (targetChoice == null) continue;
      final pt = item.bubbleCenters[targetChoice];
      if (pt == null) continue;

      final color = (resp?.invalidatedByErasure ?? false)
          ? AppHudColors.dangerRed
          : (flagged
                ? AppHudColors.warningAmber
                : (resp?.isCorrect == true
                      ? AppHudColors.lockedGreen
                      : AppHudColors.dangerRed));

      final radius = (drawW * 0.011).clamp(2.5, 4.5);
      final strokeWidth = (drawW * 0.0045).clamp(1.2, 1.8);

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;

      canvas.drawCircle(
        Offset(offX + pt.x * drawW, offY + pt.y * drawH),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OverlayMarkersPainter oldDelegate) =>
      oldDelegate.responses != responses ||
      oldDelegate.scanResult != scanResult ||
      !mapEquals(oldDelegate.keyByQ, keyByQ);
}

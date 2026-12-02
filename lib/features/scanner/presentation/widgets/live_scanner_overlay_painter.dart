import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../bordered/live_frame_analyzer.dart';

/// Paints live bordered-column lock-on polygons or fallback alignment brackets.
class LiveScannerOverlayPainter extends CustomPainter {
  LiveScannerOverlayPainter({
    required this.mode,
    required this.analysis,
    required this.expectedColumns,
  });

  final SheetMode mode;
  final LivePreviewAnalysis? analysis;
  final int expectedColumns;

  @override
  void paint(Canvas canvas, Size size) {
    final live = analysis;
    if (mode == SheetMode.borderedColumns &&
        live != null &&
        live.boxPolygonsNormalized.isNotEmpty) {
      final locked = live.isReadyToCapture;
      final strokeColor = locked
          ? AppHudColors.lockedGreen
          : AppHudColors.warningAmber;

      final borderPaint = Paint()
        ..color = strokeColor
        ..strokeWidth = locked ? 3.2 : 2.4
        ..style = PaintingStyle.stroke;

      final fillPaint = Paint()
        ..color = strokeColor.withValues(alpha: locked ? 0.14 : 0.08)
        ..style = PaintingStyle.fill;

      for (final poly in live.boxPolygonsNormalized) {
        if (poly.length != 4) continue;
        final path = Path()
          ..moveTo(poly[0].x * size.width, poly[0].y * size.height)
          ..lineTo(poly[1].x * size.width, poly[1].y * size.height)
          ..lineTo(poly[2].x * size.width, poly[2].y * size.height)
          ..lineTo(poly[3].x * size.width, poly[3].y * size.height)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, borderPaint);
      }
      return;
    }

    final paint = Paint()
      ..color = AppHudColors.lockedGreen.withValues(alpha: 0.78)
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke;

    const marginX = 24.0;
    final top = size.height * 0.16;
    final bottom = size.height * 0.80;
    final left = marginX;
    final right = size.width - marginX;
    const arm = 26.0;

    canvas.drawPath(
      Path()
        ..moveTo(left, top + arm)
        ..lineTo(left, top)
        ..lineTo(left + arm, top)
        ..moveTo(right - arm, top)
        ..lineTo(right, top)
        ..lineTo(right, top + arm)
        ..moveTo(right, bottom - arm)
        ..lineTo(right, bottom)
        ..lineTo(right - arm, bottom)
        ..moveTo(left + arm, bottom)
        ..lineTo(left, bottom)
        ..lineTo(left, bottom - arm),
      paint,
    );

    if (mode == SheetMode.borderedColumns) {
      final cols = expectedColumns.clamp(2, 5);
      final guidePaint = Paint()
        ..color = AppHudColors.lockedGreen.withValues(alpha: 0.28)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;
      final w = (right - left) / cols;
      for (var i = 1; i < cols; i++) {
        final x = left + w * i;
        canvas.drawLine(
          Offset(x, top + 16),
          Offset(x, bottom - 16),
          guidePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant LiveScannerOverlayPainter oldDelegate) =>
      oldDelegate.mode != mode ||
      oldDelegate.analysis != analysis ||
      oldDelegate.expectedColumns != expectedColumns;
}

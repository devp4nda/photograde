import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/models/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/score_format.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../scanner/omr/omr_models.dart';

/// Per-question card allowing manual answer override and erasure toggling.
class GradedResponseCard extends StatelessWidget {
  const GradedResponseCard({
    super.key,
    required this.response,
    required this.answerKeyItem,
    required this.detectedItem,
    required this.decodedSheetImage,
    required this.activeChoices,
    required this.onOverrideChoice,
    required this.onToggleErasure,
  });

  final GradedResponse response;
  final AnswerKeyItem? answerKeyItem;
  final DetectedOmrItem? detectedItem;
  final ui.Image? decodedSheetImage;
  final List<AnswerChoice> activeChoices;
  final ValueChanged<AnswerChoice?> onOverrideChoice;
  final ValueChanged<bool> onToggleErasure;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final flagged =
        response.status.needsReview && !response.manuallyOverridden;

    final accentColor = response.invalidatedByErasure
        ? AppTheme.danger(context)
        : (flagged
              ? AppTheme.warning(context)
              : (response.isCorrect
                    ? AppTheme.success(context)
                    : AppTheme.danger(context)));

    final borderAccent = response.invalidatedByErasure
        ? AppTheme.dangerBorder(context)
        : (flagged ? AppTheme.warningBorder(context) : cs.border);

    final badgeLabel = response.invalidatedByErasure
        ? 'Invalidated (Erasure Limit)'
        : (flagged
              ? response.status.label
              : (response.isCorrect
                    ? 'Correct'
                    : 'Key: ${answerKeyItem?.correctChoice.label ?? '-'}'));

    final showRowCrop =
        decodedSheetImage != null &&
        detectedItem != null &&
        detectedItem!.bubbleCenters.isNotEmpty &&
        (flagged || response.hasErasure || !response.isCorrect);

    return NyCard(
      padding: const EdgeInsets.all(11),
      borderColor: borderAccent,
      borderWidth: (flagged || response.invalidatedByErasure) ? 1.4 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Q${response.questionNumber}',
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: cs.foreground,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: StatusBadge(
                  icon: response.invalidatedByErasure
                      ? LucideIcons.x
                      : (flagged
                            ? LucideIcons.triangleAlert
                            : (response.isCorrect
                                  ? LucideIcons.check
                                  : LucideIcons.x)),
                  label: badgeLabel,
                  color: accentColor,
                ),
              ),
              const Spacer(),
              Text(
                '${formatPoints(response.pointsEarned)}/${formatPoints(answerKeyItem?.points ?? 1)} pt',
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.mutedForeground,
                  ),
                ),
              ),
            ],
          ),
          if (showRowCrop) ...[
            const SizedBox(height: 8),
            BubbleRowCropStrip(
              image: decodedSheetImage!,
              bubbleCenters: detectedItem!.bubbleCenters,
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              for (final choice in activeChoices)
                NyTogglePill(
                  label: choice.label,
                  selected: response.finalChoice == choice,
                  onTap: () => onOverrideChoice(choice),
                ),
              NyTogglePill(
                label: 'Blank',
                wide: true,
                selected: response.finalChoice == null,
                onTap: () => onOverrideChoice(null),
              ),
              NyTogglePill(
                label: 'Erasure',
                wide: true,
                isWarning: true,
                selected: response.hasErasure,
                onTap: () => onToggleErasure(!response.hasErasure),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Zoomed horizontal photo strip cropped directly to a question's bubbles.
class BubbleRowCropStrip extends StatelessWidget {
  const BubbleRowCropStrip({
    super.key,
    required this.image,
    required this.bubbleCenters,
  });

  final ui.Image image;
  final Map<AnswerChoice, Point2D> bubbleCenters;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 44,
        width: double.infinity,
        decoration: BoxDecoration(
          color: cs.muted,
          border: Border.all(color: cs.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: CustomPaint(
          painter: _RowCropPainter(image: image, bubbleCenters: bubbleCenters),
        ),
      ),
    );
  }
}

class _RowCropPainter extends CustomPainter {
  _RowCropPainter({required this.image, required this.bubbleCenters});

  final ui.Image image;
  final Map<AnswerChoice, Point2D> bubbleCenters;

  @override
  void paint(Canvas canvas, Size size) {
    if (bubbleCenters.isEmpty) return;
    var minX = 1.0;
    var maxX = 0.0;
    var minY = 1.0;
    var maxY = 0.0;
    for (final pt in bubbleCenters.values) {
      minX = math.min(minX, pt.x);
      maxX = math.max(maxX, pt.x);
      minY = math.min(minY, pt.y);
      maxY = math.max(maxY, pt.y);
    }

    final spanX = math.max(maxX - minX, 0.08);
    final padLeft = (spanX * 0.34).clamp(0.03, 0.11);
    final padRight = (spanX * 0.18).clamp(0.02, 0.07);
    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();

    final leftPx = ((minX - padLeft).clamp(0.0, 1.0)) * imgW;
    final rightPx = ((maxX + padRight).clamp(0.0, 1.0)) * imgW;
    final srcW = math.max(rightPx - leftPx, 24.0);
    final centerY = ((minY + maxY) * 0.5) * imgH;
    final idealSrcH = srcW * (size.height / size.width);
    final minH = (maxY - minY) * imgH + (srcW * 0.12);
    final srcH = math.max(idealSrcH, minH).clamp(20.0, imgH).toDouble();
    final topPx = (centerY - srcH * 0.5)
        .clamp(0.0, math.max(0.0, imgH - srcH))
        .toDouble();

    final srcRect = Rect.fromLTWH(
      leftPx,
      topPx,
      math.min(srcW, imgW - leftPx),
      math.min(srcH, imgH - topPx),
    );
    final dstRect = Offset.zero & size;

    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _RowCropPainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.bubbleCenters != bubbleCenters;
}

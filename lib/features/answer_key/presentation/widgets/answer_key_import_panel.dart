import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';
import '../../answer_key_models.dart';

/// Compact 5-format offline answer-key importer bar with warnings banner.
class AnswerKeyImportPanel extends StatelessWidget {
  const AnswerKeyImportPanel({
    super.key,
    required this.rangeLabel,
    required this.itemCount,
    required this.importing,
    required this.importedSource,
    required this.warnings,
    required this.warningsDismissed,
    required this.onUploadPressed,
    required this.onDismissWarnings,
  });

  final String rangeLabel;
  final int itemCount;
  final bool importing;
  final String? importedSource;
  final List<ParseWarning> warnings;
  final bool warningsDismissed;
  final VoidCallback onUploadPressed;
  final VoidCallback onDismissWarnings;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: cs.background,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Offline 5-Format Import',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: cs.foreground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'DOCX, PDF, CSV, Excel, or Markdown ($rangeLabel)',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              OutlineButton(
                size: ButtonSize.small,
                onPressed: importing ? null : onUploadPressed,
                leading: importing
                    ? const CircularProgressIndicator(size: 14)
                    : const Icon(LucideIcons.upload, size: 15),
                child: const Text('Upload Key'),
              ),
            ],
          ),
          if (importedSource != null) ...[
            const SizedBox(height: 8),
            StatusBadge.success(
              context,
              icon: LucideIcons.check,
              label: 'Loaded $importedSource ($itemCount $rangeLabel items)',
            ),
          ],
          if (warnings.isNotEmpty && !warningsDismissed) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.warningSoft(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.warningBorder(context)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.triangleAlert,
                    size: 16,
                    color: AppTheme.warning(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Import Notes (${warnings.length})',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.warning(context),
                          ),
                        ),
                        const SizedBox(height: 3),
                        for (final w in warnings.take(4))
                          Text(
                            '• ${w.message}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.foreground,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Tooltip(
                    tooltip: const TooltipContainer(
                      child: Text('Dismiss notes'),
                    ).call,
                    child: Clickable(
                      onPressed: onDismissWarnings,
                      mouseCursor: const WidgetStatePropertyAll(
                        SystemMouseCursors.click,
                      ),
                      child: Icon(
                        LucideIcons.x,
                        size: 15,
                        color: cs.mutedForeground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/status_views.dart';
import '../export_service.dart';

class ExportGradebookSheet extends ConsumerStatefulWidget {
  const ExportGradebookSheet({
    super.key,
    required this.schoolClass,
    required this.exam,
    required this.answerKey,
    required this.submissions,
  });

  final SchoolClass schoolClass;
  final Exam exam;
  final List<AnswerKeyItem> answerKey;
  final List<SubmissionWithResponses> submissions;

  @override
  ConsumerState<ExportGradebookSheet> createState() =>
      _ExportGradebookSheetState();
}

class _ExportGradebookSheetState extends ConsumerState<ExportGradebookSheet> {
  ExportFormat? _busyFormat;

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(examExportsProvider(widget.exam.id));
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Save & Export Grades',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: cs.foreground,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${widget.submissions.length} graded paper(s) • Saved locally offline and ready to share.',
              style: TextStyle(fontSize: 12, color: cs.mutedForeground),
            ),
            const SizedBox(height: 14),
            _exportOption(
              format: ExportFormat.xlsx,
              icon: LucideIcons.fileSpreadsheet,
              subtitle: '3-sheet workbook: Summary, Responses & Item Analysis',
            ),
            const SizedBox(height: 8),
            _exportOption(
              format: ExportFormat.csv,
              icon: LucideIcons.grid3x3,
              subtitle: 'UTF-8 spreadsheet CSV (opens cleanly in Excel)',
            ),
            const SizedBox(height: 8),
            _exportOption(
              format: ExportFormat.pdf,
              icon: LucideIcons.fileText,
              subtitle: 'Printable Class Grade Report & Most Missed Items',
            ),
            const SizedBox(height: 14),
            historyAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (records) {
                if (records.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NySectionHeader(label: 'Recent Offline Exports'),
                    const SizedBox(height: 8),
                    for (final rec in records.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: NyCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                rec.format == ExportFormat.pdf
                                    ? LucideIcons.fileText
                                    : LucideIcons.fileSpreadsheet,
                                size: 16,
                                color: cs.mutedForeground,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      rec.fileName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: cs.foreground,
                                      ),
                                    ),
                                    Text(
                                      DateFormat(
                                        'MMM d, h:mm a',
                                      ).format(rec.createdAt),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: cs.mutedForeground,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton.ghost(
                                size: ButtonSize.small,
                                onPressed: () =>
                                    _shareFile(rec.filePath, rec.fileName),
                                icon: const Icon(LucideIcons.share2, size: 15),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _exportOption({
    required ExportFormat format,
    required IconData icon,
    required String subtitle,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isBusy = _busyFormat == format;
    return NyCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      onTap: _busyFormat != null ? null : () => _runExport(format),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: cs.muted,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: cs.border),
            ),
            alignment: Alignment.center,
            child: isBusy
                ? const CircularProgressIndicator(size: 16)
                : Icon(icon, size: 17, color: cs.foreground),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  format.label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: cs.foreground,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11.5, color: cs.mutedForeground),
                ),
              ],
            ),
          ),
          Icon(
            LucideIcons.chevronRight,
            size: 16,
            color: cs.mutedForeground,
          ),
        ],
      ),
    );
  }

  Future<void> _runExport(ExportFormat format) async {
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _busyFormat = format);
    try {
      final service = container.read(exportServiceProvider);
      final record = await service.generateAndSave(
        format: format,
        schoolClass: widget.schoolClass,
        exam: widget.exam,
        answerKey: widget.answerKey,
        submissions: widget.submissions,
      );
      container.invalidate(examExportsProvider(widget.exam.id));

      if (!mounted) return;
      showNyToast(context, 'Saved ${record.fileName}');
      await _shareFile(record.filePath, record.fileName);
    } on Object catch (e) {
      if (mounted) {
        showNyToast(
          context,
          'Export failed: ${userFriendlyError(e)}',
          isDestructive: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyFormat = null);
    }
  }

  Future<void> _shareFile(String path, String name) async {
    try {
      if (!await File(path).exists()) {
        if (mounted) {
          showNyToast(
            context,
            'Export file "$name" no longer exists on device.',
            isDestructive: true,
          );
        }
        return;
      }
      await SharePlus.instance.share(
        ShareParams(files: [XFile(path)], text: 'PhotoGrade export: $name'),
      );
    } on Object catch (e) {
      if (mounted) {
        showNyToast(
          context,
          'Could not share file: $e',
          isDestructive: true,
        );
      }
    }
  }
}

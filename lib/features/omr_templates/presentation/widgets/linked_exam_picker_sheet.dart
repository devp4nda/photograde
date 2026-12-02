import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/widgets/status_views.dart';

/// Selection result from [showLinkedExamPickerSheet].
class LinkedExamSelection {
  const LinkedExamSelection.generic()
    : isGeneric = true,
      exam = null,
      className = '';

  const LinkedExamSelection.exam({
    required Exam this.exam,
    required this.className,
  }) : isGeneric = false;

  final bool isGeneric;
  final Exam? exam;
  final String className;
}

/// Opens a bottom sheet letting the teacher link an OMR PDF to a saved exam.
Future<LinkedExamSelection?> showLinkedExamPickerSheet({
  required BuildContext context,
  required List<({Exam exam, String className})> exams,
  required String? selectedExamId,
}) {
  final cs = Theme.of(context).colorScheme;
  return openNyBottomSheet<LinkedExamSelection>(
    context: context,
    builder: (ctx) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.65,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Link Sheet to Exam',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: cs.foreground,
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    NyCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      borderColor: selectedExamId == null
                          ? cs.primary
                          : cs.border,
                      onTap: () => closeOverlay(
                        ctx,
                        const LinkedExamSelection.generic(),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Generic Printable Sheet',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (selectedExamId == null)
                            Icon(LucideIcons.check, size: 16, color: cs.primary),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final item in exams) ...[
                      NyCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        borderColor: selectedExamId == item.exam.id
                            ? cs.primary
                            : cs.border,
                        onTap: () => closeOverlay(
                          ctx,
                          LinkedExamSelection.exam(
                            exam: item.exam,
                            className: item.className,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.exam.title,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: cs.foreground,
                                    ),
                                  ),
                                  Text(
                                    '${item.className} • ${item.exam.totalItems} items (${item.exam.choiceRangeLabel})',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: cs.mutedForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (selectedExamId == item.exam.id)
                              Icon(
                                LucideIcons.check,
                                size: 16,
                                color: cs.primary,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

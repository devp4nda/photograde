import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/widgets/status_views.dart';

/// Exam metadata card inside [ExamFormScreen].
class ExamDetailsCard extends StatelessWidget {
  const ExamDetailsCard({
    super.key,
    required this.titleCtrl,
    required this.itemsCtrl,
    required this.pointsCtrl,
    required this.passingCtrl,
    required this.examDate,
    required this.choiceCount,
    required this.onExamDateChanged,
    required this.onChoiceCountChanged,
    required this.onItemsChanged,
    this.titleError,
    this.itemsError,
    this.pointsError,
    this.passingError,
    this.onClearTitleError,
    this.onClearPointsError,
    this.onClearPassingError,
  });

  final TextEditingController titleCtrl;
  final TextEditingController itemsCtrl;
  final TextEditingController pointsCtrl;
  final TextEditingController passingCtrl;
  final DateTime examDate;
  final int choiceCount;
  final ValueChanged<DateTime> onExamDateChanged;
  final ValueChanged<int> onChoiceCountChanged;
  final ValueChanged<String> onItemsChanged;
  final String? titleError;
  final String? itemsError;
  final String? pointsError;
  final String? passingError;
  final VoidCallback? onClearTitleError;
  final VoidCallback? onClearPointsError;
  final VoidCallback? onClearPassingError;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return NyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NySectionHeader(label: 'Exam Details'),
          const SizedBox(height: 12),
          NyFormField(
            label: 'Exam Title *',
            controller: titleCtrl,
            textCapitalization: TextCapitalization.words,
            placeholder: 'e.g. Midterm Exam',
            errorText: titleError,
            onChanged: (_) => onClearTitleError?.call(),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: NyFormField(
                  label: 'Items (1–100) *',
                  controller: itemsCtrl,
                  keyboardType: TextInputType.number,
                  errorText: itemsError,
                  onChanged: onItemsChanged,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: NyFormField(
                  label: 'Points / Item *',
                  controller: pointsCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  errorText: pointsError,
                  onChanged: (_) => onClearPointsError?.call(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: NyFormField(
                  label: 'Passing Score (%) *',
                  controller: passingCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  errorText: passingError,
                  onChanged: (_) => onClearPassingError?.call(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Exam Date',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: cs.foreground,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: DatePicker(
                        value: examDate,
                        theme: const DatePickerTheme(mode: PromptMode.dialog),
                        placeholder: Text(
                          DateFormat('MMM d, y').format(examDate),
                        ),
                        onChanged: (d) {
                          if (d != null) onExamDateChanged(d);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Answer Choices per Question',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: cs.foreground,
            ),
          ),
          const SizedBox(height: 6),
          NySegmentedBar<int>(
            value: choiceCount,
            onChanged: onChoiceCountChanged,
            items: const [
              (value: 4, label: '4 Choices (A–D)', icon: null),
              (value: 5, label: '5 Choices (A–E)', icon: null),
            ],
          ),
        ],
      ),
    );
  }
}

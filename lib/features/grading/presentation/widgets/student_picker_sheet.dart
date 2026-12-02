import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/widgets/status_views.dart';

/// Bottom sheet for assigning a roster student or typing a custom student name.
class StudentPickerSheet extends StatefulWidget {
  const StudentPickerSheet({
    super.key,
    required this.students,
    required this.selectedStudent,
    required this.gradedStudentIds,
    required this.initialManualName,
  });

  final List<Student> students;
  final Student? selectedStudent;
  final Set<String> gradedStudentIds;
  final String initialManualName;

  @override
  State<StudentPickerSheet> createState() => _StudentPickerSheetState();
}

class _StudentPickerSheetState extends State<StudentPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  late final TextEditingController _manualCtrl = TextEditingController(
    text: widget.initialManualName,
  );

  @override
  void dispose() {
    _searchCtrl.dispose();
    _manualCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.students
        : widget.students
              .where(
                (s) =>
                    s.fullName.toLowerCase().contains(q) ||
                    s.studentCode.toLowerCase().contains(q),
              )
              .toList();

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Assign Student',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: cs.foreground,
                      ),
                    ),
                  ),
                  OutlineButton(
                    size: ButtonSize.small,
                    onPressed: () => closeOverlay(context, (
                      student: null,
                      manualName: null,
                      quickAdd: true,
                    )),
                    leading: const Icon(LucideIcons.userPlus, size: 14),
                    child: const Text('New'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              NySearchField(
                controller: _searchCtrl,
                placeholder: 'Search roster by name or ID...',
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              if (filtered.isNotEmpty)
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, idx) {
                      final s = filtered[idx];
                      final isSelected = widget.selectedStudent?.id == s.id;
                      final alreadyGraded =
                          widget.gradedStudentIds.contains(s.id) &&
                          !isSelected;
                      return NyCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        borderColor: isSelected ? cs.primary : cs.border,
                        borderWidth: isSelected ? 1.5 : 1,
                        onTap: () => closeOverlay(context, (
                          student: s,
                          manualName: null,
                          quickAdd: false,
                        )),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.fullName,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: cs.foreground,
                                    ),
                                  ),
                                  if (s.studentCode.isNotEmpty)
                                    Text(
                                      'ID: ${s.studentCode}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: cs.mutedForeground,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (alreadyGraded)
                              const NyPill(
                                outlined: true,
                                label: 'Graded',
                              ),
                            if (isSelected)
                              Icon(
                                LucideIcons.check,
                                size: 16,
                                color: cs.primary,
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    widget.students.isEmpty
                        ? 'No roster students yet. Enter a name manually below or tap New.'
                        : 'No matching roster students.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.mutedForeground,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 10),
              Text(
                'Or enter name manually',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: cs.mutedForeground,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _manualCtrl,
                      textCapitalization: TextCapitalization.words,
                      placeholder: const Text('e.g. Dela Cruz, Juan'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PrimaryButton(
                    size: ButtonSize.small,
                    onPressed: () {
                      final name = _manualCtrl.text.trim();
                      if (name.isEmpty) return;
                      closeOverlay(context, (
                        student: null,
                        manualName: name,
                        quickAdd: false,
                      ));
                    },
                    child: const Text('Use'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

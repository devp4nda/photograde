import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/models/entities.dart';
import '../../../../core/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';
import '../../application/class_commands.dart';
import '../../roster_importer.dart';
import 'student_form_dialog.dart';

/// Student roster management tab inside [ClassDetailScreen].
class ClassStudentsTab extends ConsumerStatefulWidget {
  const ClassStudentsTab({super.key, required this.classId});

  final String classId;

  @override
  ConsumerState<ClassStudentsTab> createState() => _ClassStudentsTabState();
}

class _ClassStudentsTabState extends ConsumerState<ClassStudentsTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studentsAsync = ref.watch(classStudentsProvider(widget.classId));
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlineButton(
                      size: ButtonSize.small,
                      onPressed: () => _importRoster(context),
                      leading: const Icon(LucideIcons.upload, size: 15),
                      child: const Text('Import CSV/XLSX'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PrimaryButton(
                      size: ButtonSize.small,
                      onPressed: () => _showStudentDialog(context),
                      leading: const Icon(LucideIcons.userPlus, size: 15),
                      child: const Text('Add Student'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              NySearchField(
                controller: _searchCtrl,
                placeholder: 'Search roster by name or student ID...',
                onChanged: (v) => setState(() => _query = v.trim()),
              ),
            ],
          ),
        ),
        Expanded(
          child: studentsAsync.when(
            loading: () => const NyLoadingView(),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () =>
                  ref.invalidate(classStudentsProvider(widget.classId)),
            ),
            data: (students) {
              if (students.isEmpty) {
                return EmptyStateView(
                  icon: LucideIcons.users,
                  title: 'No students in roster',
                  message:
                      'Add students one by one or import a CSV / Excel file with Student ID and Full Name columns.',
                  actionLabel: 'Add Student',
                  onAction: () => _showStudentDialog(context),
                );
              }

              final q = _query.toLowerCase();
              final filtered = q.isEmpty
                  ? students
                  : students
                        .where(
                          (s) =>
                              s.fullName.toLowerCase().contains(q) ||
                              s.studentCode.toLowerCase().contains(q),
                        )
                        .toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Text(
                    'No students match "$_query".',
                    style: TextStyle(fontSize: 13, color: cs.mutedForeground),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final s = filtered[index];
                  return NyCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: cs.muted,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: AppTheme.tabular(
                              TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: cs.foreground,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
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
                                  style: AppTheme.tabular(
                                    TextStyle(
                                      fontSize: 11.5,
                                      color: cs.mutedForeground,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Tooltip(
                          tooltip: const TooltipContainer(
                            child: Text('Student actions'),
                          ).call,
                          child: IconButton.ghost(
                            size: ButtonSize.small,
                            onPressed: () => _showStudentActions(context, s),
                            icon: Icon(
                              LucideIcons.ellipsisVertical,
                              size: 16,
                              color: cs.mutedForeground,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _showStudentActions(BuildContext context, Student s) async {
    final action = await showNyActionSheet<String>(
      context: context,
      title: s.fullName,
      options: const [
        NyActionOption(
          value: 'edit',
          label: 'Edit Student',
          icon: LucideIcons.pencil,
        ),
        NyActionOption(
          value: 'delete',
          label: 'Remove from Roster',
          icon: LucideIcons.trash2,
          isDestructive: true,
        ),
      ],
    );

    if (!context.mounted) return;
    if (action == 'edit') {
      await _showStudentDialog(context, existing: s);
    } else if (action == 'delete') {
      final commands = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(classCommandsProvider);
      final ok = await showConfirmDialog(
        context: context,
        title: 'Remove "${s.fullName}"?',
        message:
            'Existing graded submissions keep their saved student name snapshot.',
        confirmLabel: 'Remove',
        isDestructive: true,
      );
      if (ok) {
        await commands.deleteStudent(
          classId: widget.classId,
          studentId: s.id,
        );
        if (context.mounted) {
          showNyToast(context, 'Removed "${s.fullName}"');
        }
      }
    }
  }

  Future<void> _showStudentDialog(
    BuildContext context, {
    Student? existing,
  }) async {
    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(classCommandsProvider);
    final result = await showNyDialog<({String fullName, String studentCode})>(
      context: context,
      builder: (_) => StudentFormDialog(existing: existing),
    );

    if (result != null) {
      await commands.upsertStudent(
        id: existing?.id,
        classId: widget.classId,
        fullName: result.fullName,
        studentCode: result.studentCode,
      );
      if (context.mounted) {
        showNyToast(
          context,
          existing == null
              ? 'Added ${result.fullName}'
              : 'Updated ${result.fullName}',
        );
      }
    }
  }

  Future<void> _importRoster(BuildContext context) async {
    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(classCommandsProvider);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'xlsx'],
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final parsed = RosterImportService.parseFile(
        bytes: bytes,
        fileName: file.name,
      );
      if (parsed.isEmpty) {
        if (context.mounted) {
          showNyToast(
            context,
            'No student rows found in the selected file.',
            isDestructive: true,
          );
        }
        return;
      }

      final inserted = await commands.importRoster(
        classId: widget.classId,
        entries: parsed,
      );

      if (context.mounted) {
        showNyToast(
          context,
          'Imported $inserted new student(s) (${parsed.length - inserted} duplicate/blank skipped).',
        );
      }
    } on Object catch (e) {
      if (context.mounted) {
        showNyToast(
          context,
          'Roster import failed: ${userFriendlyError(e)}',
          isDestructive: true,
        );
      }
    }
  }
}

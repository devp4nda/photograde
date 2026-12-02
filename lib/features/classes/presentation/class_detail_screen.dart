import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../core/models/entities.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/status_views.dart';
import 'widgets/class_exams_tab.dart';
import 'widgets/class_students_tab.dart';

enum _ClassTab { exams, students }

class ClassDetailScreen extends ConsumerStatefulWidget {
  const ClassDetailScreen({super.key, required this.classId});

  final String classId;

  @override
  ConsumerState<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends ConsumerState<ClassDetailScreen> {
  _ClassTab _tab = _ClassTab.exams;

  @override
  Widget build(BuildContext context) {
    final classAsync = ref.watch(classDetailProvider(widget.classId));

    return NyAsyncScaffold<SchoolClass>(
      value: classAsync,
      title: 'Class',
      notFoundMessage: 'Class not found.',
      onRetry: () => ref.invalidate(classDetailProvider(widget.classId)),
      builder: (schoolClass) {
        final subtitle = [
          if (schoolClass.subject.isNotEmpty) schoolClass.subject,
          if (schoolClass.schoolYear.isNotEmpty) schoolClass.schoolYear,
        ].join(' • ');

        return Scaffold(
          headers: [
            NyHeaderBar(
              title: schoolClass.name,
              subtitle: subtitle.isEmpty ? null : subtitle,
              showBack: true,
              trailing: [
                if (_tab == _ClassTab.exams)
                  PrimaryButton(
                    size: ButtonSize.small,
                    onPressed: () =>
                        context.push(AppRoutes.examNew(widget.classId)),
                    leading: const Icon(LucideIcons.plus, size: 15),
                    child: const Text('New Exam'),
                  ),
              ],
              bottom: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: NySegmentedBar<_ClassTab>(
                  value: _tab,
                  onChanged: (next) => setState(() => _tab = next),
                  items: const [
                    (
                      value: _ClassTab.exams,
                      label: 'Exams',
                      icon: LucideIcons.fileText,
                    ),
                    (
                      value: _ClassTab.students,
                      label: 'Students',
                      icon: LucideIcons.users,
                    ),
                  ],
                ),
              ),
            ),
          ],
          child: _tab == _ClassTab.exams
              ? ClassExamsTab(classId: widget.classId)
              : ClassStudentsTab(classId: widget.classId),
        );
      },
    );
  }
}

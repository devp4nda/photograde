import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../core/models/entities.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_views.dart';
import '../application/class_commands.dart';
import 'widgets/active_exam_resume_card.dart';
import 'widgets/class_form_dialog.dart';
import 'widgets/class_summary_card.dart';

class ClassesScreen extends ConsumerWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classesAsync = ref.watch(classSummariesProvider);
    final activeResumeAsync = ref.watch(activeExamResumeProvider);
    final cs = Theme.of(context).colorScheme;
    final disableAnims = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      headers: [
        NyHeaderBar(
          title: 'PhotoGrade',
          subtitleWidget: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: AppTheme.success(context),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '100% Offline • Local SQLite',
                style: TextStyle(fontSize: 11.5, color: cs.mutedForeground),
              ),
            ],
          ),
          trailing: [
            const NyThemeToggleButton(),
            PrimaryButton(
              size: ButtonSize.small,
              onPressed: () => _showClassDialog(context),
              leading: const Icon(LucideIcons.plus, size: 15),
              child: const Text('New Class'),
            ),
          ],
        ),
      ],
      child: classesAsync.when(
        loading: () => const NyLoadingView(),
        error: (err, _) => ErrorStateView(
          message: err.toString(),
          onRetry: () => ref.invalidate(classSummariesProvider),
        ),
        data: (classes) {
          if (classes.isEmpty) {
            return EmptyStateView(
              icon: LucideIcons.school,
              title: 'Create your first class',
              message:
                  'Organize your exams, student rosters, and offline gradebooks by class or section.',
              actionLabel: 'New Class',
              onAction: () => _showClassDialog(context),
            );
          }

          final activeResume = activeResumeAsync.value;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              if (activeResume != null) ...[
                if (disableAnims)
                  ActiveExamResumeCard(resume: activeResume)
                else
                  ActiveExamResumeCard(
                    resume: activeResume,
                  ).animate().fadeIn(duration: 160.ms),
                const SizedBox(height: 18),
              ],
              NySectionHeader(
                label: 'Classes (${classes.length})',
                trailing: classes.first.schoolClass.schoolYear.isNotEmpty
                    ? Text(
                        classes.first.schoolClass.schoolYear,
                        style: Theme.of(context).typography.mono.copyWith(
                          fontSize: 11,
                          color: cs.mutedForeground,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < classes.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                ClassSummaryCard(
                  summary: classes[i],
                  onTap: () => context.push(
                    AppRoutes.classDetail(classes[i].schoolClass.id),
                  ),
                  onEdit: () => _showClassDialog(
                    context,
                    existing: classes[i].schoolClass,
                  ),
                  onDelete: () => _deleteClass(
                    context,
                    classes[i].schoolClass,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteClass(BuildContext context, SchoolClass c) async {
    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(classCommandsProvider);
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete "${c.name}"?',
      message:
          'This removes the class, its student roster, and all exams and grades inside it. This cannot be undone.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;
    await commands.deleteClass(c.id);
    if (context.mounted) {
      showNyToast(context, 'Deleted class "${c.name}"');
    }
  }

  Future<void> _showClassDialog(
    BuildContext context, {
    SchoolClass? existing,
  }) async {
    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(classCommandsProvider);
    final result =
        await showNyDialog<({String name, String subject, String schoolYear})>(
          context: context,
          builder: (_) => ClassFormDialog(existing: existing),
        );

    if (result != null) {
      final created = await commands.upsertClass(
        id: existing?.id,
        name: result.name,
        subject: result.subject,
        schoolYear: result.schoolYear,
      );
      if (existing != null) {
        if (context.mounted) {
          showNyToast(context, 'Updated "${created.name}"');
        }
      } else if (context.mounted) {
        showNyToast(context, 'Created class "${created.name}"');
        unawaited(context.push(AppRoutes.classDetail(created.id)));
      }
    }
  }
}

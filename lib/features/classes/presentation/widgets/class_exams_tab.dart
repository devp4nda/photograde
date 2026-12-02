import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/providers.dart';
import '../../../../core/widgets/status_views.dart';

/// Exams list tab inside [ClassDetailScreen].
class ClassExamsTab extends ConsumerWidget {
  const ClassExamsTab({super.key, required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final examsAsync = ref.watch(classExamsProvider(classId));
    final cs = Theme.of(context).colorScheme;

    return examsAsync.when(
      loading: () => const NyLoadingView(),
      error: (err, _) => ErrorStateView(
        message: err.toString(),
        onRetry: () => ref.invalidate(classExamsProvider(classId)),
      ),
      data: (exams) {
        if (exams.isEmpty) {
          return EmptyStateView(
            icon: LucideIcons.fileText,
            title: 'No exams yet',
            message:
                'Create a multiple-choice exam, upload your answer key (DOCX, PDF, CSV, Excel, or Markdown), and start grading.',
            actionLabel: 'Create Exam',
            onAction: () => context.push(AppRoutes.examNew(classId)),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          itemCount: exams.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final summary = exams[index];
            final exam = summary.exam;
            final hasKey = summary.keyItemCount > 0;

            return NyCard(
              padding: const EdgeInsets.all(14),
              onTap: () => context.push(AppRoutes.examDashboard(exam.id)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              exam.title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: cs.foreground,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${exam.sheetMode.displayName} • ${exam.erasurePolicyLabel}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: cs.mutedForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('MMM d, y').format(exam.examDate),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (hasKey)
                        StatusBadge.success(
                          context,
                          icon: LucideIcons.keyRound,
                          label: 'Key: ${summary.keyItemCount}',
                        )
                      else
                        StatusBadge.warning(
                          context,
                          icon: LucideIcons.triangleAlert,
                          label: 'Key Missing',
                        ),
                      NyPill(
                        label: '${summary.submissionCount} Graded',
                        mono: true,
                      ),
                      if (summary.averagePercent != null)
                        NyPill(
                          outlined: true,
                          mono: true,
                          label:
                              'Avg ${summary.averagePercent!.toStringAsFixed(1)}%',
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

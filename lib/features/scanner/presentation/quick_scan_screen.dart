import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_views.dart';

class QuickScanScreen extends ConsumerStatefulWidget {
  const QuickScanScreen({super.key, required this.onGoToClasses});

  final VoidCallback onGoToClasses;

  @override
  ConsumerState<QuickScanScreen> createState() => _QuickScanScreenState();
}

class _QuickScanScreenState extends ConsumerState<QuickScanScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final examsAsync = ref.watch(allExamsProvider);
    final cs = Theme.of(context).colorScheme;
    final disableAnims = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      headers: const [
        NyHeaderBar(
          title: 'Quick Scan',
          subtitle: 'Jump straight into offline camera or gallery scanning',
          trailing: [NyThemeToggleButton()],
        ),
      ],
      child: examsAsync.when(
        loading: () => const NyLoadingView(),
        error: (err, _) => ErrorStateView(
          message: err.toString(),
          onRetry: () => ref.invalidate(allExamsProvider),
        ),
        data: (exams) {
          if (exams.isEmpty) {
            return EmptyStateView(
              icon: LucideIcons.scanLine,
              title: 'No exams ready to scan',
              message:
                  'Create a class and exam first, upload your answer key, then come back here to scan papers in seconds.',
              actionLabel: 'Go to Classes',
              onAction: widget.onGoToClasses,
            );
          }

          final q = _query.toLowerCase();
          final filtered = q.isEmpty
              ? exams
              : exams
                    .where(
                      (item) =>
                          item.exam.title.toLowerCase().contains(q) ||
                          item.className.toLowerCase().contains(q) ||
                          item.exam.sheetMode.displayName
                              .toLowerCase()
                              .contains(q),
                    )
                    .toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: NySearchField(
                  controller: _searchCtrl,
                  placeholder: 'Filter exams by title, class, or sheet mode...',
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No exams match "$_query".',
                          style: TextStyle(
                            fontSize: 13,
                            color: cs.mutedForeground,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final exam = item.exam;
                          final card = NyCard(
                            padding: const EdgeInsets.all(13),
                            onTap: () => context.push(
                              AppRoutes.examDashboard(exam.id),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: cs.muted,
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(color: cs.border),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    LucideIcons.scanLine,
                                    size: 18,
                                    color: cs.foreground,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        exam.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: cs.foreground,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.className} • ${exam.totalItems} items (${exam.choiceRangeLabel})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.tabular(
                                          TextStyle(
                                            fontSize: 12,
                                            color: cs.mutedForeground,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      NyPill(
                                        outlined: true,
                                        label: exam.sheetSummaryLabel,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PrimaryButton(
                                  size: ButtonSize.small,
                                  onPressed: () =>
                                      context.push(AppRoutes.scan(exam.id)),
                                  leading: const Icon(
                                    LucideIcons.camera,
                                    size: 15,
                                  ),
                                  child: const Text('Scan'),
                                ),
                              ],
                            ),
                          );

                          if (disableAnims) return card;
                          return card
                              .animate()
                              .fadeIn(
                                duration: 150.ms,
                                delay: (index.clamp(0, 6) * 20).ms,
                              );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

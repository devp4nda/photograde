import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'core/navigation/app_routes.dart';
import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/status_views.dart';
import 'features/answer_key/presentation/answer_key_editor_screen.dart';
import 'features/classes/presentation/class_detail_screen.dart';
import 'features/classes/presentation/classes_screen.dart';
import 'features/exams/presentation/exam_form_screen.dart';
import 'features/grading/presentation/exam_dashboard_screen.dart';
import 'features/grading/presentation/submission_review_screen.dart';
import 'features/omr_templates/presentation/templates_screen.dart';
import 'features/scanner/calibrated/grid_calibration_screen.dart';
import 'features/scanner/presentation/quick_scan_screen.dart';
import 'features/scanner/presentation/scan_capture_screen.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.homeClasses,
    errorBuilder: (context, state) => Scaffold(
      headers: const [NyHeaderBar(title: 'Page Not Found', showBack: true)],
      child: ErrorStateView(
        message: 'The requested screen could not be opened.',
        onRetry: () => context.go(AppRoutes.homeClasses),
      ),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.homeRoot,
        redirect: (_, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return AppRoutes.home(tab: tab);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            _HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.homeClasses,
                builder: (_, _) => const ClassesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.homeQuickScan,
                builder: (context, _) => QuickScanScreen(
                  onGoToClasses: () => StatefulNavigationShell.of(context).goBranch(0),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.homeTemplates,
                builder: (_, _) => const TemplatesScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.classDetailPattern,
        builder: (_, state) => ClassDetailScreen(
          classId: state.pathParameters['classId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.examNewPattern,
        builder: (_, state) => ExamFormScreen(
          classId: state.pathParameters['classId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.examEditPattern,
        builder: (_, state) => ExamFormScreen(
          classId: state.pathParameters['classId']!,
          examId: state.pathParameters['examId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.examDashboardPattern,
        builder: (_, state) => ExamDashboardScreen(
          examId: state.pathParameters['examId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.answerKeyPattern,
        builder: (_, state) => AnswerKeyEditorScreen(
          examId: state.pathParameters['examId']!,
          fromCreate: state.uri.queryParameters['fromCreate'] == 'true',
        ),
      ),
      GoRoute(
        path: AppRoutes.scanPattern,
        builder: (_, state) => ScanCaptureScreen(
          examId: state.pathParameters['examId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.calibratePattern,
        builder: (_, state) => GridCalibrationScreen(
          examId: state.pathParameters['examId']!,
          initialImagePath: state.uri.queryParameters['imagePath'],
        ),
      ),
      GoRoute(
        path: AppRoutes.reviewPattern,
        builder: (_, state) {
          final queue = state.extra is ScanReviewQueue
              ? state.extra as ScanReviewQueue
              : null;
          final submissionId = state.uri.queryParameters['submissionId'];
          return SubmissionReviewScreen(
            examId: state.pathParameters['examId']!,
            queue: queue,
            submissionId: submissionId,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.templatesPattern,
        builder: (_, state) => TemplatesScreen(
          initialExamId: state.uri.queryParameters['examId'],
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class PhotoGradeApp extends ConsumerWidget {
  const PhotoGradeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(goRouterProvider);

    return ShadcnApp.router(
      title: 'PhotoGrade',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}

class _HomeShell extends StatelessWidget {
  const _HomeShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _classesKey = ValueKey<int>(0);
  static const _quickScanKey = ValueKey<int>(1);
  static const _templatesKey = ValueKey<int>(2);

  Key get _selectedKey => switch (navigationShell.currentIndex) {
    0 => _classesKey,
    1 => _quickScanKey,
    _ => _templatesKey,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      footers: [
        const Divider(),
        SafeArea(
          top: false,
          child: NavigationBar(
            backgroundColor: theme.colorScheme.background,
            alignment: NavigationBarAlignment.spaceAround,
            labelType: NavigationLabelType.all,
            labelPosition: NavigationLabelPosition.bottom,
            selectedKey: _selectedKey,
            onSelected: (key) {
              if (key is ValueKey<int>) {
                navigationShell.goBranch(
                  key.value,
                  initialLocation: key.value == navigationShell.currentIndex,
                );
              }
            },
            children: const [
              NavigationItem(
                key: _classesKey,
                label: Text('Classes'),
                child: Icon(LucideIcons.school),
              ),
              NavigationItem(
                key: _quickScanKey,
                label: Text('Quick Scan'),
                child: Icon(LucideIcons.scanLine),
              ),
              NavigationItem(
                key: _templatesKey,
                label: Text('Templates'),
                child: Icon(LucideIcons.printer),
              ),
            ],
          ),
        ),
      ],
      child: navigationShell,
    );
  }
}

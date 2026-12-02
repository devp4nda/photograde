import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photograde/app.dart';
import 'package:photograde/core/database/app_database.dart';
import 'package:photograde/core/database/repositories.dart';
import 'package:photograde/core/models/entities.dart';
import 'package:photograde/core/models/enums.dart';
import 'package:photograde/core/providers.dart';
import 'package:photograde/core/theme/app_theme.dart';
import 'package:photograde/core/theme/theme_mode_storage.dart';
import 'package:photograde/core/widgets/status_views.dart';
import 'package:photograde/features/classes/presentation/classes_screen.dart';
import 'package:photograde/features/grading/presentation/submission_review_screen.dart';
import 'package:photograde/features/scanner/omr/omr_models.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers/test_database.dart';

Future<void> _pumpUntilReady(
  WidgetTester tester,
  bool Function() isReady,
) async {
  for (var i = 0; i < 40 && !isReady(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pump();
}

void main() {

  testWidgets(
    'PhotoGradeApp renders shadcn New York home navigation, empty state, and theme toggle',
    (tester) async {
      late AppDatabase appDb;
      await tester.runAsync(() async {
        appDb = await openInMemoryTestDatabase();
      });
      addTearDown(() => tester.runAsync(() => appDb.close()));

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(appDb),
          themeModeStorageProvider.overrideWithValue(InMemoryThemeModeStorage()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const PhotoGradeApp(),
        ),
      );
      await _pumpUntilReady(
        tester,
        () => container.read(classSummariesProvider).hasValue,
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('PhotoGrade'), findsOneWidget);
      expect(find.text('Create your first class'), findsOneWidget);
      expect(find.text('Classes'), findsOneWidget);
      expect(find.text('Quick Scan'), findsOneWidget);
      expect(find.text('Templates'), findsOneWidget);
      expect(container.read(themeModeProvider), ThemeMode.system);

      // Tap Light/Dark toggle button and verify ThemeMode switches off system.
      final moonOrSun = find.byIcon(LucideIcons.moon).evaluate().isNotEmpty
          ? find.byIcon(LucideIcons.moon)
          : find.byIcon(LucideIcons.sun);
      expect(moonOrSun, findsOneWidget);
      await tester.tap(moonOrSun);
      await tester.pump(const Duration(milliseconds: 250));
      expect(container.read(themeModeProvider), isNot(ThemeMode.system));

      // Switch to Quick Scan tab and wait for SQLite FFI FutureProvider.
      await tester.tap(find.text('Quick Scan'));
      await tester.pump();
      await _pumpUntilReady(
        tester,
        () => container.read(allExamsProvider).hasValue,
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('No exams ready to scan'), findsOneWidget);

      // Switch to Templates tab and verify scoped Material PdfPreview bridge mounts cleanly.
      await tester.tap(find.text('Templates'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('OMR Templates'), findsOneWidget);
      expect(find.text('50 Items'), findsOneWidget);
      expect(find.text('5 Choices (A–E)'), findsOneWidget);
    },
  );

  testWidgets('ClassesScreen keeps active exam resume card visible under disableAnimations', (tester) async {
    late AppDatabase appDb;
    await tester.runAsync(() async {
      appDb = await openInMemoryTestDatabase();
      final classRepo = ClassRepository(appDb);
      final examRepo = ExamRepository(appDb);
      final cls = await classRepo.upsertClass(name: 'BSIT 2A');
      final exam = await examRepo.upsertExam(
        classId: cls.id,
        title: 'Unit Test 1',
        totalItems: 1,
        sheetMode: SheetMode.borderedColumns,
        omrTemplateType: OmrTemplateType.items20,
        passingPercent: 75,
        defaultPoints: 1,
        examDate: DateTime(2026, 12, 1),
      );
      await examRepo.replaceAnswerKey(
        examId: exam.id,
        items: [
          AnswerKeyItem(
            id: 'k1',
            examId: exam.id,
            questionNumber: 1,
            correctChoice: AnswerChoice.a,
          ),
        ],
      );
    });
    addTearDown(() => tester.runAsync(() => appDb.close()));

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(
          disableAnimations: true,
          reduceMotion: true,
        );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(appDb),
        themeModeStorageProvider.overrideWithValue(InMemoryThemeModeStorage()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ShadcnApp(
          theme: AppTheme.light(),
          home: const ClassesScreen(),
        ),
      ),
    );
    await _pumpUntilReady(
      tester,
      () =>
          container.read(classSummariesProvider).hasValue &&
          container.read(activeExamResumeProvider).hasValue,
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('CONTINUE GRADING'), findsOneWidget);
    expect(find.text('Unit Test 1'), findsOneWidget);
    final fadeTransitions = tester.widgetList<FadeTransition>(
      find.ancestor(
        of: find.text('CONTINUE GRADING'),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(
      fadeTransitions.every((f) => f.opacity.value > 0.9),
      isTrue,
    );
  });

  testWidgets('SubmissionReviewScreen shows error state when both queue and submissionId are missing', (tester) async {
    late AppDatabase appDb;
    late String classId;
    late String examId;
    await tester.runAsync(() async {
      appDb = await openInMemoryTestDatabase();
      final classRepo = ClassRepository(appDb);
      final examRepo = ExamRepository(appDb);
      final cls = await classRepo.upsertClass(name: 'BSCS 3A');
      classId = cls.id;
      final exam = await examRepo.upsertExam(
        classId: cls.id,
        title: 'Review Test',
        totalItems: 1,
        sheetMode: SheetMode.borderedColumns,
        omrTemplateType: OmrTemplateType.items20,
        passingPercent: 75,
        defaultPoints: 1,
        examDate: DateTime(2026, 12, 1),
      );
      examId = exam.id;
      await examRepo.replaceAnswerKey(
        examId: exam.id,
        items: [
          AnswerKeyItem(
            id: 'k1',
            examId: exam.id,
            questionNumber: 1,
            correctChoice: AnswerChoice.b,
          ),
        ],
      );
    });
    addTearDown(() => tester.runAsync(() => appDb.close()));

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(appDb),
        themeModeStorageProvider.overrideWithValue(InMemoryThemeModeStorage()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ShadcnApp(
          theme: AppTheme.light(),
          home: SubmissionReviewScreen(examId: examId),
        ),
      ),
    );
    await _pumpUntilReady(
      tester,
      () =>
          container.read(examDetailProvider(examId)).hasValue &&
          container.read(examAnswerKeyProvider(examId)).hasValue &&
          container.read(classStudentsProvider(classId)).hasValue &&
          container.read(examSubmissionsProvider(examId)).hasValue,
    );
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('No scanned paper data available to review.'), findsOneWidget);
  });

  testWidgets('SubmissionReviewScreen renders draft queue without build-phase setState', (tester) async {
    late AppDatabase appDb;
    late String classId;
    late String examId;
    await tester.runAsync(() async {
      appDb = await openInMemoryTestDatabase();
      final classRepo = ClassRepository(appDb);
      final examRepo = ExamRepository(appDb);
      final cls = await classRepo.upsertClass(name: 'BSCS 3A');
      classId = cls.id;
      final exam = await examRepo.upsertExam(
        classId: cls.id,
        title: 'Review Test',
        totalItems: 1,
        sheetMode: SheetMode.borderedColumns,
        omrTemplateType: OmrTemplateType.items20,
        passingPercent: 75,
        defaultPoints: 1,
        examDate: DateTime(2026, 12, 1),
      );
      examId = exam.id;
      await examRepo.replaceAnswerKey(
        examId: exam.id,
        items: [
          AnswerKeyItem(
            id: 'k1',
            examId: exam.id,
            questionNumber: 1,
            correctChoice: AnswerChoice.b,
          ),
        ],
      );
    });
    addTearDown(() => tester.runAsync(() => appDb.close()));

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(appDb),
        themeModeStorageProvider.overrideWithValue(InMemoryThemeModeStorage()),
      ],
    );
    addTearDown(container.dispose);

    final queue = ScanReviewQueue(
      examId: examId,
      drafts: [
        const ScannedPaperDraft(
          imagePath: '/nonexistent/sample.jpg',
          scanMode: SheetMode.borderedColumns,
          scanResult: OmrScanResult(
            templateType: OmrTemplateType.items20,
            imageWidth: 800,
            imageHeight: 1100,
            fiducialCornersNormalized: [
              Point2D(0.05, 0.05),
              Point2D(0.95, 0.05),
              Point2D(0.95, 0.95),
              Point2D(0.05, 0.95),
            ],
            items: [
              DetectedOmrItem(
                questionNumber: 1,
                detectedChoice: AnswerChoice.b,
                status: ResponseStatus.detected,
                confidence: 0.98,
                fillScores: {AnswerChoice.b: 0.9},
                bubbleCenters: {},
              ),
            ],
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ShadcnApp(
          theme: AppTheme.light(),
          home: SubmissionReviewScreen(examId: examId, queue: queue),
        ),
      ),
    );
    await _pumpUntilReady(
      tester,
      () =>
          container.read(examDetailProvider(examId)).hasValue &&
          container.read(examAnswerKeyProvider(examId)).hasValue &&
          container.read(classStudentsProvider(classId)).hasValue &&
          container.read(examSubmissionsProvider(examId)).hasValue,
    );
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('1 / 1  (100.0%)'), findsOneWidget);
    expect(find.text('PASS'), findsOneWidget);
  });

  testWidgets('StatefulShellRoute.indexedStack preserves QuickScanScreen search state across tab switches', (tester) async {
    late AppDatabase appDb;
    await tester.runAsync(() async {
      appDb = await openInMemoryTestDatabase();
      final classRepo = ClassRepository(appDb);
      final examRepo = ExamRepository(appDb);
      final cls = await classRepo.upsertClass(name: 'BSCS 4A');
      await examRepo.upsertExam(
        classId: cls.id,
        title: 'Midterm Physics',
        totalItems: 10,
        sheetMode: SheetMode.borderedColumns,
        omrTemplateType: OmrTemplateType.items20,
        passingPercent: 75,
        defaultPoints: 1,
        examDate: DateTime(2026, 12, 1),
      );
      await examRepo.upsertExam(
        classId: cls.id,
        title: 'Final Chemistry',
        totalItems: 10,
        sheetMode: SheetMode.borderedColumns,
        omrTemplateType: OmrTemplateType.items20,
        passingPercent: 75,
        defaultPoints: 1,
        examDate: DateTime(2026, 12, 2),
      );
    });
    addTearDown(() => tester.runAsync(() => appDb.close()));

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(appDb),
        themeModeStorageProvider.overrideWithValue(InMemoryThemeModeStorage()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PhotoGradeApp(),
      ),
    );
    await _pumpUntilReady(
      tester,
      () => container.read(classSummariesProvider).hasValue,
    );
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.text('Quick Scan'));
    await tester.pump();
    await _pumpUntilReady(
      tester,
      () => container.read(allExamsProvider).hasValue,
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Midterm Physics'), findsOneWidget);
    expect(find.text('Final Chemistry'), findsOneWidget);

    final searchFinder = find.descendant(
      of: find.byType(NySearchField),
      matching: find.byType(TextField),
    );
    await tester.enterText(searchFinder, 'Physics');
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Midterm Physics'), findsOneWidget);
    expect(find.text('Final Chemistry'), findsNothing);

    await tester.tap(find.text('Templates'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('OMR Templates'), findsOneWidget);

    await tester.tap(find.text('Quick Scan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Midterm Physics'), findsOneWidget);
    expect(find.text('Final Chemistry'), findsNothing);
    expect(tester.widget<TextField>(searchFinder).controller?.text, 'Physics');
  });
}

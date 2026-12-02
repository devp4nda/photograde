import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show ThemeMode;

import '../features/answer_key/parsers/answer_key_import_service.dart';
import '../features/exports/export_service.dart';
import '../features/grading/domain/scan_review_queue.dart';
import '../features/grading/scoring_engine.dart';
import '../features/omr_templates/omr_pdf_generator.dart';
import 'database/app_database.dart';
import 'database/repositories.dart';
import 'models/entities.dart';
import 'theme/theme_mode_storage.dart';

/// Overridden in `main.dart` after opening SQLite on device.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('appDatabaseProvider must be overridden at startup');
});

/// Injectable offline theme storage (override in tests with [InMemoryThemeModeStorage]).
final themeModeStorageProvider = Provider<ThemeModeStorage>(
  (ref) => const FileThemeModeStorage(),
);

/// Overridden in `main.dart` after reading saved theme preference (defaults to system).
final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.system);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  Future<void> _pendingSave = Future<void>.value();

  @override
  ThemeMode build() => ref.watch(initialThemeModeProvider);

  Future<void> setMode(ThemeMode mode) {
    state = mode;
    final storage = ref.read(themeModeStorageProvider);
    _pendingSave = _pendingSave.then((_) => storage.save(mode));
    return _pendingSave;
  }

  Future<void> toggleFromBrightness(bool currentlyDark) async {
    final next = currentlyDark ? ThemeMode.light : ThemeMode.dark;
    await setMode(next);
  }

  Future<void> useSystem() async {
    await setMode(ThemeMode.system);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Holds the active scanned-paper batch pending teacher review across navigation.
class ActiveScanReviewQueueNotifier extends Notifier<ScanReviewQueue?> {
  @override
  ScanReviewQueue? build() => null;

  void setQueue(ScanReviewQueue? queue) {
    state = queue;
  }

  void clear() {
    state = null;
  }
}

final activeScanReviewQueueProvider =
    NotifierProvider<ActiveScanReviewQueueNotifier, ScanReviewQueue?>(
      ActiveScanReviewQueueNotifier.new,
    );

final classRepositoryProvider = Provider<ClassRepository>(
  (ref) => ClassRepository(ref.watch(appDatabaseProvider)),
);

final examRepositoryProvider = Provider<ExamRepository>(
  (ref) => ExamRepository(ref.watch(appDatabaseProvider)),
);

final submissionRepositoryProvider = Provider<SubmissionRepository>(
  (ref) => SubmissionRepository(ref.watch(appDatabaseProvider)),
);

final exportRepositoryProvider = Provider<ExportRepository>(
  (ref) => ExportRepository(ref.watch(appDatabaseProvider)),
);

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(ref.watch(exportRepositoryProvider)),
);

final answerKeyImportServiceProvider = Provider<AnswerKeyImportService>(
  (ref) => AnswerKeyImportService(),
);

final omrPdfGeneratorProvider = Provider<OmrPdfGenerator>(
  (ref) => OmrPdfGenerator(),
);

final classSummariesProvider = FutureProvider<List<ClassSummary>>((ref) {
  return ref.watch(classRepositoryProvider).listClassSummaries();
});

final activeExamResumeProvider = FutureProvider<ActiveExamResume?>((ref) {
  return ref.watch(examRepositoryProvider).getActiveExamResume();
});

final classDetailProvider = FutureProvider.autoDispose
    .family<SchoolClass?, String>((ref, classId) {
      return ref.watch(classRepositoryProvider).getClass(classId);
    });

final classStudentsProvider = FutureProvider.autoDispose
    .family<List<Student>, String>((ref, classId) {
      return ref.watch(classRepositoryProvider).listStudents(classId);
    });

final classExamsProvider = FutureProvider.autoDispose
    .family<List<ExamSummary>, String>((ref, classId) {
      return ref.watch(examRepositoryProvider).listExamsForClass(classId);
    });

final allExamsProvider = FutureProvider<List<({Exam exam, String className})>>((
  ref,
) {
  return ref.watch(examRepositoryProvider).listAllExamsWithClass();
});

final examDetailProvider = FutureProvider.autoDispose.family<Exam?, String>((
  ref,
  examId,
) {
  return ref.watch(examRepositoryProvider).getExam(examId);
});

final examAnswerKeyProvider = FutureProvider.autoDispose
    .family<List<AnswerKeyItem>, String>((ref, examId) {
      return ref.watch(examRepositoryProvider).getAnswerKey(examId);
    });

final examSubmissionsProvider = FutureProvider.autoDispose
    .family<List<SubmissionWithResponses>, String>((ref, examId) {
      return ref.watch(submissionRepositoryProvider).listForExam(examId);
    });

final examExportsProvider = FutureProvider.autoDispose
    .family<List<ExportRecord>, String>((ref, examId) {
      return ref.watch(exportRepositoryProvider).listForExam(examId);
    });

final examAnalyticsProvider = Provider.autoDispose
    .family<ExamAnalytics?, String>((ref, examId) {
      final exam = ref.watch(examDetailProvider(examId)).value;
      final answerKey = ref.watch(examAnswerKeyProvider(examId)).value;
      final submissions = ref.watch(examSubmissionsProvider(examId)).value;
      if (exam == null || answerKey == null || submissions == null) {
        return null;
      }
      return ScoringEngine.computeAnalytics(
        answerKey: answerKey,
        submissions: submissions,
        choiceCount: exam.choiceCount,
      );
    });

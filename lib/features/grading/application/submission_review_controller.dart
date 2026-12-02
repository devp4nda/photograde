import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../../scanner/omr/omr_models.dart';
import '../domain/scan_review_queue.dart';
import '../scoring_engine.dart';

const _uuid = Uuid();

/// Response list filter options on [SubmissionReviewScreen].
enum ReviewFilter { all, flagged, erasures, incorrect }

/// Manages review session state, overrides, image asset decoding, and cached scoring.
class SubmissionReviewController extends ChangeNotifier {
  SubmissionReviewController({String Function()? idGenerator})
    : _idGenerator = idGenerator ?? _uuid.v4;

  final String Function() _idGenerator;

  ScanReviewQueue? _sessionQueue;
  int _queueIndex = 0;
  String? _activeSubmissionId;
  String? _imagePath;
  ui.Image? _decodedSheetImage;
  String? _decodedImagePath;
  String? _checkedImagePath;
  bool _imageFileExists = false;
  OmrScanResult? _scanResult;
  SheetMode? _draftScanMode;
  List<GradedResponse> _responses = const [];
  Student? _selectedStudent;
  String _manualName = '';
  ReviewFilter _filter = ReviewFilter.all;
  bool _showOverlayMarkers = true;
  bool _initialized = false;
  String? _initError;
  bool _disposed = false;

  // Cached GradingOutcome inputs/outputs.
  GradingOutcome? _cachedOutcome;
  String? _cachedExamId;
  double? _cachedPassingPercent;
  int? _cachedMaxAllowedErasures;
  List<GradedResponse>? _cachedResponses;
  List<AnswerKeyItem>? _cachedAnswerKey;

  ScanReviewQueue? get sessionQueue => _sessionQueue;
  int get queueIndex => _queueIndex;
  int get queueTotal => _sessionQueue?.drafts.length ?? 1;
  bool get hasMoreInQueue =>
      _sessionQueue != null && _queueIndex + 1 < queueTotal;

  String? get activeSubmissionId => _activeSubmissionId;
  String? get imagePath => _imagePath;
  ui.Image? get decodedSheetImage => _decodedSheetImage;
  bool get imageFileExists => _imageFileExists;
  OmrScanResult? get scanResult => _scanResult;
  SheetMode? get draftScanMode => _draftScanMode;
  List<GradedResponse> get responses => _responses;
  Student? get selectedStudent => _selectedStudent;
  String get manualName => _manualName;
  ReviewFilter get filter => _filter;
  bool get showOverlayMarkers => _showOverlayMarkers;
  bool get initialized => _initialized;
  String? get initError => _initError;

  String? get assignedDisplayName {
    if (_selectedStudent != null) return _selectedStudent!.fullName;
    final trimmed = _manualName.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Returns cached [GradingOutcome] unless exam scoring config, key, or responses changed.
  GradingOutcome outcomeFor({
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
  }) {
    final canReuse =
        _cachedOutcome != null &&
        _cachedExamId == exam.id &&
        _cachedPassingPercent == exam.passingPercent &&
        _cachedMaxAllowedErasures == exam.maxAllowedErasures &&
        identical(_cachedResponses, _responses) &&
        identical(_cachedAnswerKey, answerKey);
    if (canReuse) {
      return _cachedOutcome!;
    }

    final computed = ScoringEngine.recalculate(
      answerKey: answerKey,
      responses: _responses,
      passingPercent: exam.passingPercent,
      maxAllowedErasures: exam.maxAllowedErasures,
    );
    _cachedExamId = exam.id;
    _cachedPassingPercent = exam.passingPercent;
    _cachedMaxAllowedErasures = exam.maxAllowedErasures;
    _cachedResponses = _responses;
    _cachedAnswerKey = answerKey;
    _cachedOutcome = computed;
    return computed;
  }

  List<GradedResponse> visibleResponses(GradingOutcome outcome) {
    return outcome.responses.where((r) {
      return switch (_filter) {
        ReviewFilter.all => true,
        ReviewFilter.flagged => r.status.needsReview && !r.manuallyOverridden,
        ReviewFilter.erasures => r.hasErasure,
        ReviewFilter.incorrect => !r.isCorrect,
      };
    }).toList();
  }

  void setInitError(String message) {
    _initError = message;
    _notifySafely();
  }

  void initFromSubmission({
    required SubmissionWithResponses loaded,
    required List<Student> students,
  }) {
    _sessionQueue = null;
    _queueIndex = 0;
    _activeSubmissionId = loaded.submission.id;
    _imagePath = loaded.submission.imagePath;
    _imageFileExists = false;
    _checkedImagePath = null;
    _decodedImagePath = null;
    _decodedSheetImage?.dispose();
    _decodedSheetImage = null;
    _scanResult = null;
    _draftScanMode = loaded.submission.scanMode;
    _responses = loaded.responses;
    _cachedOutcome = null;
    _selectedStudent = students
        .where((s) => s.id == loaded.submission.studentId)
        .firstOrNull;
    _manualName = loaded.submission.studentNameSnapshot;
    _filter = ReviewFilter.all;
    _initError = null;
    _initialized = true;
    _notifySafely();
  }

  void initFromQueue({
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<Student> students,
    required List<SubmissionWithResponses> existingSubs,
    required ScanReviewQueue queue,
    int index = 0,
  }) {
    if (queue.drafts.isEmpty) {
      setInitError('No scanned paper data available to review.');
      return;
    }
    _sessionQueue = queue;
    loadDraft(
      exam: exam,
      answerKey: answerKey,
      students: students,
      existingSubs: existingSubs,
      index: index,
    );
  }

  void loadDraft({
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
    required List<Student> students,
    required List<SubmissionWithResponses> existingSubs,
    required int index,
  }) {
    final queue = _sessionQueue;
    if (queue == null || index < 0 || index >= queue.drafts.length) {
      setInitError('No scanned paper data available to review.');
      return;
    }

    final draft = queue.drafts[index];
    final subId = _idGenerator();
    final outcome = ScoringEngine.gradeDetected(
      submissionId: subId,
      answerKey: answerKey,
      detectedItems: draft.scanResult.items,
      passingPercent: exam.passingPercent,
      maxAllowedErasures: exam.maxAllowedErasures,
    );

    final alreadyGradedIds = existingSubs
        .map((s) => s.submission.studentId)
        .whereType<String>()
        .toSet();
    final nextUngraded = students
        .where((s) => !alreadyGradedIds.contains(s.id))
        .firstOrNull;

    _queueIndex = index;
    _activeSubmissionId = subId;
    _imagePath = draft.imagePath;
    _imageFileExists = false;
    _checkedImagePath = null;
    _decodedImagePath = null;
    _decodedSheetImage?.dispose();
    _decodedSheetImage = null;
    _scanResult = draft.scanResult;
    _draftScanMode = draft.scanMode;
    _responses = outcome.responses;
    _cachedOutcome = null;
    _selectedStudent = nextUngraded;
    _manualName = nextUngraded?.fullName ?? '';
    _filter = outcome.flaggedCount > 0
        ? ReviewFilter.flagged
        : ReviewFilter.all;
    _initError = null;
    _initialized = true;
    _notifySafely();
  }

  Future<void> refreshImageAssets() async {
    final path = _imagePath;
    if (path == null) return;

    if (path != _checkedImagePath) {
      _checkedImagePath = path;
      final exists = await File(path).exists();
      if (_disposed || _checkedImagePath != path) return;
      if (_imageFileExists != exists) {
        _imageFileExists = exists;
        _notifySafely();
      }
      if (!exists) return;
    } else if (!_imageFileExists) {
      return;
    }

    if (_scanResult == null || path == _decodedImagePath) return;
    _decodedImagePath = path;
    try {
      final file = File(path);
      if (!await file.exists()) return;
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (_disposed || _decodedImagePath != path) {
        frame.image.dispose();
        return;
      }
      _decodedSheetImage?.dispose();
      _decodedSheetImage = frame.image;
      _notifySafely();
    } on Object catch (_) {
      // Optional row crops stay omitted if image decoding fails.
    }
  }

  void overrideChoice(int questionNumber, AnswerChoice? choice) {
    _responses = _responses.map((r) {
      if (r.questionNumber != questionNumber) return r;
      return r.copyWith(
        finalChoice: choice,
        clearFinalChoice: choice == null,
        manuallyOverridden: true,
      );
    }).toList();
    _cachedOutcome = null;
    _notifySafely();
  }

  void toggleErasure(int questionNumber, bool hasErasure) {
    _responses = _responses.map((r) {
      if (r.questionNumber != questionNumber) return r;
      return r.copyWith(
        hasErasure: hasErasure,
        manuallyOverridden: true,
      );
    }).toList();
    _cachedOutcome = null;
    _notifySafely();
  }

  void selectStudent(Student student) {
    _selectedStudent = student;
    _manualName = student.fullName;
    _notifySafely();
  }

  void setManualName(String name) {
    _selectedStudent = null;
    _manualName = name;
    _notifySafely();
  }

  void setFilter(ReviewFilter next) {
    if (_filter == next) return;
    _filter = next;
    _notifySafely();
  }

  void toggleOverlayMarkers() {
    _showOverlayMarkers = !_showOverlayMarkers;
    _notifySafely();
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _decodedSheetImage?.dispose();
    _decodedSheetImage = null;
    super.dispose();
  }
}

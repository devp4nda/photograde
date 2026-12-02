import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/providers.dart';
import '../../../core/utils/score_format.dart';
import '../../../core/widgets/status_views.dart';
import '../application/exam_commands.dart';
import 'exam_form_validator.dart';
import 'widgets/erasure_policy_card.dart';
import 'widgets/exam_details_card.dart';
import 'widgets/sheet_mode_card.dart';

class ExamFormScreen extends ConsumerStatefulWidget {
  const ExamFormScreen({
    super.key,
    required this.classId,
    this.examId,
  });

  final String classId;
  final String? examId;

  @override
  ConsumerState<ExamFormScreen> createState() => _ExamFormScreenState();
}

class _ExamFormScreenState extends ConsumerState<ExamFormScreen> {
  final _titleCtrl = TextEditingController();
  final _itemsCtrl = TextEditingController(text: '50');
  final _passingCtrl = TextEditingController(text: '75');
  final _pointsCtrl = TextEditingController(text: '1');
  final _erasureLimitCtrl = TextEditingController(text: '2');
  final _colsCtrl = TextEditingController(text: '3');
  final _rowsPerColCtrl = TextEditingController(text: '20');

  SheetMode _sheetMode = SheetMode.borderedColumns;
  OmrTemplateType _templateType = OmrTemplateType.items50;
  int _choiceCount = 5;
  ErasurePolicyMode _erasurePolicy = ErasurePolicyMode.strict;
  DateTime _examDate = DateTime.now();
  String? _existingCalibrationJson;
  bool _loaded = false;
  bool _loadScheduled = false;
  bool _saving = false;

  String? _titleError;
  String? _itemsError;
  String? _pointsError;
  String? _passingError;
  String? _colsError;
  String? _rowsError;
  String? _erasureError;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _itemsCtrl.dispose();
    _passingCtrl.dispose();
    _pointsCtrl.dispose();
    _erasureLimitCtrl.dispose();
    _colsCtrl.dispose();
    _rowsPerColCtrl.dispose();
    super.dispose();
  }

  void _scheduleExamHydration(Exam exam) {
    if (_loaded || _loadScheduled) return;
    _loadScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _loaded) return;
      _titleCtrl.text = exam.title;
      _itemsCtrl.text = exam.totalItems.toString();
      _passingCtrl.text = exam.passingPercent.toStringAsFixed(0);
      _pointsCtrl.text = formatPoints(exam.defaultPoints);
      _colsCtrl.text = exam.sheetColumns.toString();
      _rowsPerColCtrl.text = exam.rowsPerColumn.toString();
      if (exam.maxAllowedErasures != null && exam.maxAllowedErasures! > 0) {
        _erasureLimitCtrl.text = exam.maxAllowedErasures.toString();
      }
      setState(() {
        _loaded = true;
        _sheetMode = exam.sheetMode;
        _templateType = exam.omrTemplateType;
        _choiceCount = exam.choiceCount;
        _examDate = exam.examDate;
        _existingCalibrationJson = exam.calibrationJson;
        if (exam.maxAllowedErasures == null) {
          _erasurePolicy = ErasurePolicyMode.unlimited;
        } else if (exam.maxAllowedErasures == 0) {
          _erasurePolicy = ErasurePolicyMode.strict;
        } else {
          _erasurePolicy = ErasurePolicyMode.limited;
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.examId != null && !_loaded) {
      final examAsync = ref.watch(examDetailProvider(widget.examId!));
      examAsync.whenData((exam) {
        if (exam != null) _scheduleExamHydration(exam);
      });
    }

    return Scaffold(
      headers: [
        NyHeaderBar(
          title: widget.examId == null ? 'New Exam' : 'Edit Exam',
          subtitle: 'Multiple-choice configuration (A–D or A–E)',
          showBack: true,
        ),
      ],
      footers: [
        NyBottomActionBar(
          child: SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              onPressed: _saving ? null : _save,
              leading: _saving
                  ? const CircularProgressIndicator(size: 16)
                  : const Icon(LucideIcons.arrowRight, size: 16),
              child: Text(
                widget.examId == null
                    ? 'Continue to Answer Key'
                    : 'Save Exam Changes',
              ),
            ),
          ),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          ExamDetailsCard(
            titleCtrl: _titleCtrl,
            itemsCtrl: _itemsCtrl,
            pointsCtrl: _pointsCtrl,
            passingCtrl: _passingCtrl,
            examDate: _examDate,
            choiceCount: _choiceCount,
            titleError: _titleError,
            itemsError: _itemsError,
            pointsError: _pointsError,
            passingError: _passingError,
            onClearTitleError: () {
              if (_titleError != null) setState(() => _titleError = null);
            },
            onClearPointsError: () {
              if (_pointsError != null) setState(() => _pointsError = null);
            },
            onClearPassingError: () {
              if (_passingError != null) setState(() => _passingError = null);
            },
            onItemsChanged: _handleItemsChanged,
            onExamDateChanged: (d) => setState(() => _examDate = d),
            onChoiceCountChanged: (c) => setState(() => _choiceCount = c),
          ),
          const SizedBox(height: 12),
          SheetModeCard(
            sheetMode: _sheetMode,
            templateType: _templateType,
            colsCtrl: _colsCtrl,
            rowsPerColCtrl: _rowsPerColCtrl,
            colsError: _colsError,
            rowsError: _rowsError,
            onClearColsError: () {
              if (_colsError != null) setState(() => _colsError = null);
            },
            onClearRowsError: () {
              if (_rowsError != null) setState(() => _rowsError = null);
            },
            onSheetModeChanged: (mode) => setState(() => _sheetMode = mode),
            onTemplateTypeChanged: (t) => setState(() => _templateType = t),
          ),
          const SizedBox(height: 12),
          ErasurePolicyCard(
            policy: _erasurePolicy,
            erasureLimitCtrl: _erasureLimitCtrl,
            erasureError: _erasureError,
            onClearErasureError: () {
              if (_erasureError != null) setState(() => _erasureError = null);
            },
            onPolicyChanged: (p) => setState(() => _erasurePolicy = p),
          ),
        ],
      ),
    );
  }

  void _handleItemsChanged(String val) {
    if (_itemsError != null) setState(() => _itemsError = null);
    final parsed = int.tryParse(val);
    if (parsed != null && parsed >= 1 && parsed <= 100) {
      setState(() {
        _templateType = OmrTemplateType.bestFitForCount(parsed);
        if (_sheetMode == SheetMode.borderedColumns) {
          final rows = int.tryParse(_rowsPerColCtrl.text.trim()) ?? 20;
          final neededCols = ((parsed - 1) ~/ rows) + 1;
          if (neededCols > (int.tryParse(_colsCtrl.text.trim()) ?? 3)) {
            _colsCtrl.text = neededCols.clamp(1, 6).toString();
          }
        }
      });
    }
  }

  Future<void> _save() async {
    final check = ExamFormValidator.validate(
      title: _titleCtrl.text,
      itemsText: _itemsCtrl.text,
      pointsText: _pointsCtrl.text,
      passingText: _passingCtrl.text,
      sheetMode: _sheetMode,
      colsText: _colsCtrl.text,
      rowsPerColText: _rowsPerColCtrl.text,
      erasurePolicy: _erasurePolicy,
      erasureLimitText: _erasureLimitCtrl.text,
    );

    setState(() {
      _titleError = check.titleError;
      _itemsError = check.itemsError;
      _pointsError = check.pointsError;
      _passingError = check.passingError;
      _colsError = check.colsError;
      _rowsError = check.rowsError;
      _erasureError = check.erasureError;
    });
    if (!check.isValid) return;

    final items = check.parsedItems!;
    if (items > _templateType.maxItems) {
      _templateType = OmrTemplateType.bestFitForCount(items);
    }

    final int? maxAllowedErasures = switch (_erasurePolicy) {
      ErasurePolicyMode.strict => 0,
      ErasurePolicyMode.limited => check.parsedErasureLimit,
      ErasurePolicyMode.unlimited => null,
    };

    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(examCommandsProvider);
    setState(() => _saving = true);
    try {
      final saved = await commands.upsertExam(
        id: widget.examId,
        classId: widget.classId,
        title: _titleCtrl.text,
        totalItems: items,
        sheetMode: _sheetMode,
        omrTemplateType: _templateType,
        passingPercent: check.parsedPassing!,
        defaultPoints: check.parsedPoints!,
        examDate: _examDate,
        choiceCount: _choiceCount,
        maxAllowedErasures: maxAllowedErasures,
        sheetColumns: check.parsedCols ?? 3,
        rowsPerColumn: check.parsedRows ?? 20,
        calibrationJson: _existingCalibrationJson,
      );

      if (!mounted) return;
      if (widget.examId == null) {
        context.pushReplacement(
          AppRoutes.answerKey(saved.id, fromCreate: true),
        );
      } else {
        showNyToast(context, 'Exam settings saved');
        context.pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

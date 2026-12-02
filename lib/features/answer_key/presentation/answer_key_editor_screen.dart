import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/providers.dart';
import '../../../core/utils/score_format.dart';
import '../../../core/widgets/status_views.dart';
import '../../exams/application/exam_commands.dart';
import '../answer_key_models.dart';
import 'widgets/answer_key_import_panel.dart';
import 'widgets/answer_key_row_tile.dart';
import 'widgets/points_input_dialog.dart';

const _uuid = Uuid();

class AnswerKeyEditorScreen extends ConsumerStatefulWidget {
  const AnswerKeyEditorScreen({
    super.key,
    required this.examId,
    this.fromCreate = false,
  });

  final String examId;
  final bool fromCreate;

  @override
  ConsumerState<AnswerKeyEditorScreen> createState() =>
      _AnswerKeyEditorScreenState();
}

class _AnswerKeyEditorScreenState
    extends ConsumerState<AnswerKeyEditorScreen> {
  final List<EditableKeyRow> _rows = [];
  List<ParseWarning> _warnings = const [];
  bool _warningsDismissed = false;
  String? _importedSource;
  bool _initialized = false;
  bool _initScheduled = false;
  bool _importing = false;
  bool _saving = false;

  void _scheduleRowsHydration(Exam exam, List<AnswerKeyItem> existingKey) {
    if (_initialized || _initScheduled) return;
    _initScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _initialized) return;
      setState(() {
        _initialized = true;
        _rows.clear();
        if (existingKey.isNotEmpty) {
          _rows.addAll(
            existingKey.map(
              (e) => EditableKeyRow(
                questionNumber: e.questionNumber,
                choice: e.correctChoice,
                points: e.points,
              ),
            ),
          );
        } else {
          for (var q = 1; q <= exam.totalItems; q++) {
            _rows.add(
              EditableKeyRow(
                questionNumber: q,
                choice: AnswerChoice.a,
                points: exam.defaultPoints,
              ),
            );
          }
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final examAsync = ref.watch(examDetailProvider(widget.examId));
    final keyAsync = ref.watch(examAnswerKeyProvider(widget.examId));
    final cs = Theme.of(context).colorScheme;

    return NyAsyncScaffold<Exam>(
      value: examAsync,
      title: 'Answer Key',
      notFoundMessage: 'Exam not found.',
      onRetry: () => ref.invalidate(examDetailProvider(widget.examId)),
      builder: (exam) {
        if (!_initialized && !keyAsync.hasValue && keyAsync.isLoading) {
          return Scaffold(
            headers: [NyHeaderBar(title: exam.title, showBack: true)],
            child: const NyLoadingView(),
          );
        }
        if (!_initialized && keyAsync.hasError) {
          return Scaffold(
            headers: [NyHeaderBar(title: exam.title, showBack: true)],
            child: ErrorStateView(
              message: keyAsync.error.toString(),
              onRetry: () =>
                  ref.invalidate(examAnswerKeyProvider(widget.examId)),
            ),
          );
        }

        if (!_initialized && keyAsync.hasValue) {
          _scheduleRowsHydration(exam, keyAsync.value!);
          return Scaffold(
            headers: [NyHeaderBar(title: exam.title, showBack: true)],
            child: const NyLoadingView(),
          );
        }

        final activeChoices = AnswerChoice.forCount(exam.choiceCount);
        final rangeLabel = exam.choiceRangeLabel;
        final totalPts = _rows.fold<double>(0, (sum, r) => sum + r.points);

        return Scaffold(
          headers: [
            NyHeaderBar(
              title: 'Answer Key ($rangeLabel)',
              subtitle:
                  '${exam.title} • ${_rows.length} items (${formatPoints(totalPts)} pts)',
              showBack: true,
              trailing: [
                Tooltip(
                  tooltip: const TooltipContainer(
                    child: Text('Set points for all items'),
                  ).call,
                  child: IconButton.outline(
                    size: ButtonSize.small,
                    onPressed: _rows.isEmpty ? null : _setAllPointsDialog,
                    icon: const Icon(LucideIcons.slidersHorizontal, size: 15),
                  ),
                ),
                Tooltip(
                  tooltip: const TooltipContainer(
                    child: Text('Add item'),
                  ).call,
                  child: IconButton.outline(
                    size: ButtonSize.small,
                    onPressed: _rows.length >= 100
                        ? null
                        : () {
                            setState(() {
                              _rows.add(
                                EditableKeyRow(
                                  questionNumber: _rows.length + 1,
                                  choice: AnswerChoice.a,
                                  points: exam.defaultPoints,
                                ),
                              );
                            });
                          },
                    icon: const Icon(LucideIcons.plus, size: 15),
                  ),
                ),
              ],
            ),
          ],
          footers: [
            NyBottomActionBar(
              child: SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  onPressed: _saving || _rows.isEmpty
                      ? null
                      : () => _save(exam),
                  leading: _saving
                      ? const CircularProgressIndicator(size: 16)
                      : const Icon(LucideIcons.check, size: 16),
                  child: Text('Save Answer Key (${_rows.length} items)'),
                ),
              ),
            ),
          ],
          child: Column(
            children: [
              AnswerKeyImportPanel(
                rangeLabel: rangeLabel,
                itemCount: _rows.length,
                importing: _importing,
                importedSource: _importedSource,
                warnings: _warnings,
                warningsDismissed: _warningsDismissed,
                onUploadPressed: () => _pickAndParseFile(exam),
                onDismissWarnings: () =>
                    setState(() => _warningsDismissed = true),
              ),
              const Divider(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                color: cs.muted.withValues(alpha: 0.55),
                child: Row(
                  children: [
                    SizedBox(
                      width: 38,
                      child: Text(
                        '#',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: cs.mutedForeground,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'CORRECT CHOICE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                          color: cs.mutedForeground,
                        ),
                      ),
                    ),
                    Text(
                      'WEIGHT',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: cs.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _rows.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final row = _rows[index];
                    return AnswerKeyRowTile(
                      row: row,
                      activeChoices: activeChoices,
                      onChoiceChanged: (choice) =>
                          setState(() => row.choice = choice),
                      onEditPoints: () => _editItemPoints(row),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickAndParseFile(Exam exam) async {
    setState(() => _importing = true);
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['docx', 'pdf', 'csv', 'xlsx', 'md'],
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final result = await ref
          .read(answerKeyImportServiceProvider)
          .parseBytes(
            bytes: bytes,
            fileName: picked.name,
            defaultPoints: exam.defaultPoints,
            maxChoices: exam.choiceCount,
          );

      if (!mounted) return;
      setState(() {
        _warnings = result.warnings;
        _warningsDismissed = false;
        _importedSource = picked.name;
        if (result.entries.isNotEmpty) {
          _rows
            ..clear()
            ..addAll(
              result.entries.map(
                (e) => EditableKeyRow(
                  questionNumber: e.questionNumber,
                  choice: e.choice,
                  points: e.points,
                ),
              ),
            );
        }
      });

      if (result.entries.isEmpty) {
        showNyToast(
          context,
          'No ${exam.choiceRangeLabel} items detected in that file. Check the import notes.',
          isDestructive: true,
        );
      }
    } on Object catch (e) {
      if (mounted) {
        showNyToast(
          context,
          'Could not read file: ${userFriendlyError(e)}',
          isDestructive: true,
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _editItemPoints(EditableKeyRow row) async {
    final updated = await showNyDialog<double>(
      context: context,
      builder: (_) => PointsInputDialog(
        title: 'Points for Item ${row.questionNumber}',
        fieldLabel: 'Points',
        initialValue: formatPoints(row.points),
        confirmLabel: 'Apply',
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => row.points = updated);
  }

  Future<void> _setAllPointsDialog() async {
    final updated = await showNyDialog<double>(
      context: context,
      builder: (_) => const PointsInputDialog(
        title: 'Set Points for All Items',
        fieldLabel: 'Points per item',
        initialValue: '1',
        confirmLabel: 'Apply to All',
      ),
    );
    if (!mounted || updated == null) return;
    setState(() {
      for (final r in _rows) {
        r.points = updated;
      }
    });
  }

  Future<void> _save(Exam exam) async {
    final commands = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(examCommandsProvider);
    setState(() => _saving = true);
    try {
      final items = _rows
          .map(
            (r) => AnswerKeyItem(
              id: _uuid.v4(),
              examId: exam.id,
              questionNumber: r.questionNumber,
              correctChoice: r.choice,
              points: r.points,
            ),
          )
          .toList();

      final upgradedTemplate = items.length > exam.omrTemplateType.maxItems
          ? OmrTemplateType.bestFitForCount(items.length)
          : null;

      await commands.saveAnswerKey(
        exam: exam,
        items: items,
        omrTemplateType: upgradedTemplate,
      );

      if (!mounted) return;
      showNyToast(context, 'Saved answer key (${items.length} items)');
      if (widget.fromCreate) {
        context.pushReplacement(AppRoutes.examDashboard(exam.id));
      } else if (context.canPop()) {
        context.pop();
      } else {
        context.pushReplacement(AppRoutes.examDashboard(exam.id));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/material_bridge_scope.dart';
import '../../../core/widgets/status_views.dart';
import 'widgets/linked_exam_picker_sheet.dart';

class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key, this.initialExamId});

  final String? initialExamId;

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  OmrTemplateType _selectedTemplate = OmrTemplateType.items50;
  int _itemCount = 50;
  int _choiceCount = 5;
  String _title = 'Multiple-Choice Answer Sheet';
  String _className = '';
  String? _selectedExamId;
  bool _appliedInitialExam = false;
  bool _initialExamScheduled = false;

  void _scheduleInitialExamHydration(
    ({Exam exam, String className}) match,
  ) {
    if (_appliedInitialExam || _initialExamScheduled) return;
    _initialExamScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _appliedInitialExam) return;
      setState(() {
        _appliedInitialExam = true;
        _selectedExamId = match.exam.id;
        _selectedTemplate = match.exam.omrTemplateType;
        _itemCount = match.exam.totalItems;
        _choiceCount = match.exam.choiceCount;
        _title = match.exam.title;
        _className = match.className;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final examsAsync = ref.watch(allExamsProvider);
    final cs = Theme.of(context).colorScheme;

    examsAsync.whenData((exams) {
      if (!_appliedInitialExam && widget.initialExamId != null) {
        final match = exams
            .where((e) => e.exam.id == widget.initialExamId)
            .firstOrNull;
        if (match != null) {
          _scheduleInitialExamHydration(match);
        }
      }
    });

    final linkedLabel = _selectedExamId == null
        ? 'Generic Printable Sheet'
        : '$_title${_className.isEmpty ? '' : ' ($_className)'}';

    return Scaffold(
      headers: [
        NyHeaderBar(
          title: 'OMR Templates',
          subtitle: 'Printable A4 sheets with 4 corner fiducial markers',
          showBack: widget.initialExamId != null,
          trailing: const [NyThemeToggleButton()],
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: NyCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  examsAsync.maybeWhen(
                    data: (exams) {
                      if (exams.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: NySelectTrigger(
                          leadingIcon: LucideIcons.fileText,
                          label: linkedLabel,
                          backgroundColor: cs.background,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          onTap: () => _pickLinkedExam(exams),
                        ),
                      );
                    },
                    orElse: () => const SizedBox.shrink(),
                  ),
                  NySegmentedBar<OmrTemplateType>(
                    value: _selectedTemplate,
                    onChanged: (picked) {
                      setState(() {
                        _selectedTemplate = picked;
                        if (_selectedExamId == null ||
                            _itemCount > picked.maxItems) {
                          _itemCount = picked.maxItems;
                        }
                      });
                    },
                    items: const [
                      (
                        value: OmrTemplateType.items20,
                        label: '20 Items',
                        icon: null,
                      ),
                      (
                        value: OmrTemplateType.items50,
                        label: '50 Items',
                        icon: null,
                      ),
                      (
                        value: OmrTemplateType.items100,
                        label: '100 Items',
                        icon: null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  NySegmentedBar<int>(
                    value: _choiceCount,
                    onChanged: (c) => setState(() => _choiceCount = c),
                    items: const [
                      (value: 4, label: '4 Choices (A–D)', icon: null),
                      (value: 5, label: '5 Choices (A–E)', icon: null),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Print offline at 100% scale on A4 paper. Keep all 4 black corner squares visible when scanning.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: MaterialBridgeScope(
              child: PdfPreview(
                canChangePageFormat: false,
                canChangeOrientation: false,
                allowPrinting: true,
                allowSharing: true,
                pdfFileName:
                    'PhotoGrade_${_selectedTemplate.id}_${_choiceCount}ch_$_itemCount.pdf',
                build: (_) => ref
                    .read(omrPdfGeneratorProvider)
                    .generate(
                      templateType: _selectedTemplate,
                      activeItemCount: _itemCount,
                      choiceCount: _choiceCount,
                      examTitle: _title,
                      className: _className,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickLinkedExam(
    List<({Exam exam, String className})> exams,
  ) async {
    final selection = await showLinkedExamPickerSheet(
      context: context,
      exams: exams,
      selectedExamId: _selectedExamId,
    );
    if (!mounted || selection == null) return;
    setState(() {
      if (selection.isGeneric || selection.exam == null) {
        _selectedExamId = null;
        _title = 'Multiple-Choice Answer Sheet';
        _className = '';
        _itemCount = _selectedTemplate.maxItems;
      } else {
        final exam = selection.exam!;
        _selectedExamId = exam.id;
        _selectedTemplate = exam.omrTemplateType;
        _itemCount = exam.totalItems;
        _choiceCount = exam.choiceCount;
        _title = exam.title;
        _className = selection.className;
      }
    });
  }
}

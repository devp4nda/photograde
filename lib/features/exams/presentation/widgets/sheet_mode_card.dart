import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/enums.dart';
import '../../../../core/widgets/status_views.dart';

/// Answer sheet mode selector card inside [ExamFormScreen].
class SheetModeCard extends StatelessWidget {
  const SheetModeCard({
    super.key,
    required this.sheetMode,
    required this.templateType,
    required this.colsCtrl,
    required this.rowsPerColCtrl,
    required this.onSheetModeChanged,
    required this.onTemplateTypeChanged,
    this.colsError,
    this.rowsError,
    this.onClearColsError,
    this.onClearRowsError,
  });

  final SheetMode sheetMode;
  final OmrTemplateType templateType;
  final TextEditingController colsCtrl;
  final TextEditingController rowsPerColCtrl;
  final ValueChanged<SheetMode> onSheetModeChanged;
  final ValueChanged<OmrTemplateType> onTemplateTypeChanged;
  final String? colsError;
  final String? rowsError;
  final VoidCallback? onClearColsError;
  final VoidCallback? onClearRowsError;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return NyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NySectionHeader(label: 'Answer Sheet Type'),
          const SizedBox(height: 4),
          Text(
            'Multiple-choice only (open-ended sentences/paragraphs remain excluded).',
            style: TextStyle(fontSize: 12, color: cs.mutedForeground),
          ),
          const SizedBox(height: 10),
          NySelectableTile(
            selected: sheetMode == SheetMode.borderedColumns,
            title: SheetMode.borderedColumns.displayName,
            subtitle:
                'Auto-detects bordered columns (e.g. 3×20 or 5×20 A–E school sheets)',
            onTap: () => onSheetModeChanged(SheetMode.borderedColumns),
          ),
          const SizedBox(height: 8),
          NySelectableTile(
            selected: sheetMode == SheetMode.omr,
            title: SheetMode.omr.displayName,
            subtitle: 'PhotoGrade A4 sheet with 4 black corner markers',
            onTap: () => onSheetModeChanged(SheetMode.omr),
          ),
          const SizedBox(height: 8),
          NySelectableTile(
            selected: sheetMode == SheetMode.calibratedGrid,
            title: SheetMode.calibratedGrid.displayName,
            subtitle:
                'Pre-printed bubble sheets without column borders (draw grid once)',
            onTap: () => onSheetModeChanged(SheetMode.calibratedGrid),
          ),
          const SizedBox(height: 8),
          NySelectableTile(
            selected: sheetMode == SheetMode.freeSheetOcr,
            title: SheetMode.freeSheetOcr.displayName,
            subtitle: 'Handwritten A–E letters via offline on-device OCR',
            onTap: () => onSheetModeChanged(SheetMode.freeSheetOcr),
          ),
          if (sheetMode == SheetMode.borderedColumns ||
              sheetMode == SheetMode.calibratedGrid) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: NyFormField(
                    label: 'Sheet Columns',
                    controller: colsCtrl,
                    keyboardType: TextInputType.number,
                    helperText: '3 (1–60) or 5 (1–100)',
                    errorText: colsError,
                    onChanged: (_) => onClearColsError?.call(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: NyFormField(
                    label: 'Rows / Column',
                    controller: rowsPerColCtrl,
                    keyboardType: TextInputType.number,
                    helperText: 'e.g. 20',
                    errorText: rowsError,
                    onChanged: (_) => onClearRowsError?.call(),
                  ),
                ),
              ],
            ),
          ],
          if (sheetMode == SheetMode.omr) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            Text(
              'OMR Template Size',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: cs.foreground,
              ),
            ),
            const SizedBox(height: 6),
            NySegmentedBar<OmrTemplateType>(
              value: templateType,
              onChanged: onTemplateTypeChanged,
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
          ],
        ],
      ),
    );
  }
}

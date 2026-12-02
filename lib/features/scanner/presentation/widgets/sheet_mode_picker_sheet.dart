import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/models/enums.dart';
import '../../../../core/widgets/status_views.dart';

/// Opens a bottom sheet letting the teacher switch [SheetMode] live during capture.
Future<SheetMode?> showSheetModePickerSheet({
  required BuildContext context,
  required Exam exam,
}) {
  final cs = Theme.of(context).colorScheme;
  return openNyBottomSheet<SheetMode>(
    context: context,
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Select Sheet Mode',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: cs.foreground,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Switch scanning mode live for "${exam.title}".',
              style: TextStyle(fontSize: 12, color: cs.mutedForeground),
            ),
            const SizedBox(height: 12),
            for (final mode in SheetMode.values) ...[
              NySelectableTile(
                selected: exam.sheetMode == mode,
                leadingIcon: switch (mode) {
                  SheetMode.borderedColumns => LucideIcons.grid3x3,
                  SheetMode.omr => LucideIcons.scanLine,
                  SheetMode.calibratedGrid => LucideIcons.slidersHorizontal,
                  SheetMode.freeSheetOcr => LucideIcons.pencil,
                },
                showRadio: false,
                showCheck: true,
                title: mode.displayName,
                subtitle: switch (mode) {
                  SheetMode.borderedColumns =>
                    'Pre-printed bordered columns (e.g. 3×20 or 5×20 A–E bubbles)',
                  SheetMode.omr =>
                    'PhotoGrade printable sheet with 4 black corner squares',
                  SheetMode.calibratedGrid =>
                    'Tap corners on 1 sample sheet to lock any custom grid',
                  SheetMode.freeSheetOcr =>
                    'Handwritten numbered answer lists (1. A, 2. B...)',
                },
                onTap: () => closeOverlay(ctx, mode),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    ),
  );
}

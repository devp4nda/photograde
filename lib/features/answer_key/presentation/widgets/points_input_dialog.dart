import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/enums.dart';
import '../../../../core/widgets/status_views.dart';

/// Mutable answer-key row model edited on [AnswerKeyEditorScreen].
class EditableKeyRow {
  EditableKeyRow({
    required this.questionNumber,
    required this.choice,
    required this.points,
  });

  final int questionNumber;
  AnswerChoice choice;
  double points;
}

/// Modal dialog for entering point weights on a single item or across all items.
class PointsInputDialog extends StatefulWidget {
  const PointsInputDialog({
    super.key,
    required this.title,
    required this.fieldLabel,
    required this.initialValue,
    required this.confirmLabel,
  });

  final String title;
  final String fieldLabel;
  final String initialValue;
  final String confirmLabel;

  @override
  State<PointsInputDialog> createState() => _PointsInputDialogState();
}

class _PointsInputDialogState extends State<PointsInputDialog> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.initialValue,
  );
  String? _errorText;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: AlertDialog(
        title: Text(widget.title),
        content: NyFormField(
          label: widget.fieldLabel,
          controller: _ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _errorText,
          onChanged: (_) {
            if (_errorText != null) setState(() => _errorText = null);
          },
        ),
        actions: [
          OutlineButton(
            onPressed: () => closeOverlay<double>(context),
            child: const Text('Cancel'),
          ),
          PrimaryButton(
            onPressed: () {
              final v = double.tryParse(_ctrl.text.trim());
              if (v == null || !v.isFinite || v <= 0) {
                setState(() => _errorText = 'Enter points greater than 0');
                return;
              }
              closeOverlay(context, v);
            },
            child: Text(widget.confirmLabel),
          ),
        ],
      ),
    );
  }
}

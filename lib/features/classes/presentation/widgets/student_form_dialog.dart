import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/widgets/status_views.dart';

/// Shared modal dialog for adding or editing a student in a class roster.
class StudentFormDialog extends StatefulWidget {
  const StudentFormDialog({
    super.key,
    this.existing,
    this.title,
    this.confirmLabel = 'Save',
    this.namePlaceholder = 'e.g. Dela Cruz, Maria',
    this.emptyNameError = 'Student name is required',
  });

  final Student? existing;
  final String? title;
  final String confirmLabel;
  final String namePlaceholder;
  final String emptyNameError;

  @override
  State<StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends State<StudentFormDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _codeCtrl;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.fullName ?? '');
    _codeCtrl = TextEditingController(text: widget.existing?.studentCode ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedTitle =
        widget.title ?? (widget.existing == null ? 'Add Student' : 'Edit Student');
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: AlertDialog(
        title: Text(resolvedTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NyFormField(
                label: 'Full Name *',
                controller: _nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                placeholder: widget.namePlaceholder,
                errorText: _nameError,
                onChanged: (_) {
                  if (_nameError != null) {
                    setState(() => _nameError = null);
                  }
                },
              ),
              const SizedBox(height: 12),
              NyFormField(
                label: 'Student ID (optional)',
                controller: _codeCtrl,
                placeholder: 'e.g. 2026-0014',
              ),
            ],
          ),
        ),
        actions: [
          OutlineButton(
            onPressed: () =>
                closeOverlay<({String fullName, String studentCode})>(context),
            child: const Text('Cancel'),
          ),
          PrimaryButton(
            onPressed: () {
              final trimmedName = _nameCtrl.text.trim();
              if (trimmedName.isEmpty) {
                setState(() => _nameError = widget.emptyNameError);
                return;
              }
              closeOverlay(context, (
                fullName: trimmedName,
                studentCode: _codeCtrl.text.trim(),
              ));
            },
            child: Text(widget.confirmLabel),
          ),
        ],
      ),
    );
  }
}

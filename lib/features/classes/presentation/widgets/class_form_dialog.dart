import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/models/entities.dart';
import '../../../../core/widgets/status_views.dart';

/// Modal dialog for creating or editing a class/section.
class ClassFormDialog extends StatefulWidget {
  const ClassFormDialog({super.key, this.existing});

  final SchoolClass? existing;

  @override
  State<ClassFormDialog> createState() => _ClassFormDialogState();
}

class _ClassFormDialogState extends State<ClassFormDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _subjectCtrl;
  late final TextEditingController _yearCtrl;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _subjectCtrl = TextEditingController(text: widget.existing?.subject ?? '');
    _yearCtrl = TextEditingController(text: widget.existing?.schoolYear ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subjectCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: AlertDialog(
        title: Text(widget.existing == null ? 'New Class' : 'Edit Class'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NyFormField(
                label: 'Class / Section Name *',
                controller: _nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                placeholder: 'e.g. BSIT 2A or Grade 10 - Newton',
                errorText: _nameError,
                onChanged: (_) {
                  if (_nameError != null) {
                    setState(() => _nameError = null);
                  }
                },
              ),
              const SizedBox(height: 12),
              NyFormField(
                label: 'Subject (optional)',
                controller: _subjectCtrl,
                textCapitalization: TextCapitalization.words,
                placeholder: 'e.g. CCE 109L • Algorithms',
              ),
              const SizedBox(height: 12),
              NyFormField(
                label: 'School Year / Term (optional)',
                controller: _yearCtrl,
                placeholder: 'e.g. 2026-2027',
              ),
            ],
          ),
        ),
        actions: [
          OutlineButton(
            onPressed: () =>
                closeOverlay<({String name, String subject, String schoolYear})>(
                  context,
                ),
            child: const Text('Cancel'),
          ),
          PrimaryButton(
            onPressed: () {
              final trimmedName = _nameCtrl.text.trim();
              if (trimmedName.isEmpty) {
                setState(() => _nameError = 'Class name is required');
                return;
              }
              closeOverlay(context, (
                name: trimmedName,
                subject: _subjectCtrl.text.trim(),
                schoolYear: _yearCtrl.text.trim(),
              ));
            },
            child: Text(widget.existing == null ? 'Create Class' : 'Save'),
          ),
        ],
      ),
    );
  }
}

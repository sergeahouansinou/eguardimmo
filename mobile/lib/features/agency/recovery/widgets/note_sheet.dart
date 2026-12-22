import 'package:flutter/material.dart';

import '../../../../core/widgets/app_button.dart';
import 'field_set.dart';

/// Note interne du dossier ; elle s'enregistre comme une diligence de type
/// « note ».
class const NoteSheet({super.key}) extends StatefulWidget {
  @override
  State<NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState() extends State<NoteSheet> {
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _note.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'La note ne peut pas être vide.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Ajouter une note',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        FieldSet(
          children: [
            FieldBlock(
              label: 'Note interne',
              required: true,
              child: FieldText(
                controller: _note,
                placeholder: 'Observations, contexte du dossier…',
                maxLength: 500,
                maxLines: 4,
                invalid: _error != null,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
            ),
          ],
        ),
        if (_error case final message?) FieldError(message: message),
        AppButton(label: 'Enregistrer', expanded: true, onPressed: _submit),
      ],
    );
  }
}

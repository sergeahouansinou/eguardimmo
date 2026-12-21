import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';

/// Saisie d'un motif obligatoire (3 à 500 caractères, règle du serveur) ;
/// renvoie le motif nettoyé.
class const ReasonSheet({
  super.key,
  required final String title,
  required final String label,
  required final String placeholder,
  final String submitLabel = 'Continuer',
}) extends StatefulWidget {
  @override
  State<ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState() extends State<ReasonSheet> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason.text.trim();
    if (reason.length < 3) {
      setState(() => _error = 'Le motif doit faire 3 caractères au moins.');
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: widget.title,
    error: _error,
    submitLabel: widget.submitLabel,
    onSubmit: _submit,
    children: [
      AppTextField(
        label: widget.label,
        placeholder: widget.placeholder,
        controller: _reason,
        maxLines: 3,
        maxLength: 500,
      ),
    ],
  );
}

import 'package:flutter/material.dart';

import '../../../../../../core/widgets/app_sheet.dart';
import '../../../../../../core/widgets/app_text_field.dart';
import '../../../../../../core/widgets/form_sheet.dart';

/// Motif d'annulation (3 à 255 caractères, vérifié aussi par le serveur).
Future<String?> askCancelReason(BuildContext context) =>
    showAppSheet<String>(context, builder: (_) => const _CancelForm());

class const _CancelForm() extends StatefulWidget {
  @override
  State<_CancelForm> createState() => _CancelFormState();
}

class _CancelFormState() extends State<_CancelForm> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _reason.text.trim();
    if (text.length < 3 || text.length > 255) {
      setState(() => _error = 'Le motif doit faire entre 3 et 255 caractères.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: FormSheet(
      title: 'Annuler cette dépense',
      submitLabel: 'Annuler la dépense',
      error: _error,
      onSubmit: _submit,
      children: [
        AppTextField(
          label: 'Motif',
          placeholder: 'Ex. facture saisie en double',
          controller: _reason,
          maxLines: 3,
          maxLength: 255,
        ),
      ],
    ),
  );
}

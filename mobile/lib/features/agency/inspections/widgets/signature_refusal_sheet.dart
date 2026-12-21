import 'package:flutter/material.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';

/// Motif d'un refus de signer, consigné dans le PDF. Renvoie le motif nettoyé.
class const SignatureRefusalSheet({super.key}) extends StatefulWidget {
  static const minLength = 3;
  static const maxLength = 500;

  @override
  State<SignatureRefusalSheet> createState() => _SignatureRefusalSheetState();
}

class _SignatureRefusalSheetState() extends State<SignatureRefusalSheet> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason.text.trim();
    if (reason.length < SignatureRefusalSheet.minLength) {
      setState(
        () => _error = 'Indiquez le motif du refus (3 caractères au moins).',
      );
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Refus de signer',
    submitLabel: 'Consigner le refus',
    error: _error,
    onSubmit: _submit,
    children: [
      AppTextField(
        label: 'Motif du refus',
        placeholder: 'Ex. : désaccord sur l’état du parquet',
        controller: _reason,
        maxLines: 4,
        maxLength: SignatureRefusalSheet.maxLength,
      ),
    ],
  );
}

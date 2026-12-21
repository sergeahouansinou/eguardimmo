import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../widgets/date_field.dart';
import '../models/commands.dart';

final RegExp bankReferencePattern = RegExp(r'^[A-Za-z0-9._/-]+$');

/// Déclaration d'un virement exécuté à la banque : date (jamais future) et
/// référence bancaire. Le changement de compte n'est proposé qu'après un
/// refus du serveur pour ce motif.
class const ExecuteSheet({
  super.key,
  required final DateTime today,
  required final bool askAccountChange,
}) extends StatefulWidget {
  @override
  State<ExecuteSheet> createState() => _ExecuteSheetState();
}

class _ExecuteSheetState() extends State<ExecuteSheet> {
  final _reference = TextEditingController();
  late DateTime _date = widget.today;
  bool _acknowledge = false;
  String? _error;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  void _submit() {
    final reference = _reference.text.trim();
    if (reference.isNotEmpty &&
        (reference.length > 64 || !bankReferencePattern.hasMatch(reference))) {
      setState(
        () => _error =
            'Référence : lettres, chiffres et . _ / - seulement, 64 au plus.',
      );
      return;
    }
    if (widget.askAccountChange && !_acknowledge) {
      setState(
        () =>
            _error = 'Cochez la case pour reconnaître le changement de compte.',
      );
      return;
    }
    Navigator.of(context).pop(
      ExecuteCommand(
        executedOn: _date,
        reference: reference,
        acknowledgeAccountChange: _acknowledge,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Déclarer le virement exécuté',
    error: _error,
    submitLabel: 'Continuer',
    onSubmit: _submit,
    children: [
      DateField(
        label: 'Date du virement',
        value: _date,
        firstDate: DateTime(2000),
        lastDate: widget.today,
        onChanged: (date) => setState(() => _date = date),
      ),
      AppTextField(
        label: 'Référence bancaire (facultatif)',
        placeholder: 'Ex. : VIR-2026-1121',
        controller: _reference,
        maxLength: 64,
      ),
      if (widget.askAccountChange)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _acknowledge,
          onChanged: (value) => setState(() => _acknowledge = value ?? false),
          title: const Text(
            'Le compte de paiement du mandant a changé depuis la validation : '
            'je l’ai vérifié.',
          ),
        ),
    ],
  );
}

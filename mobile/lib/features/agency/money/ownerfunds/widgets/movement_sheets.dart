import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../widgets/amount_field.dart';
import '../../widgets/date_field.dart';
import '../models/commands.dart';
import 'execute_sheet.dart';

/// Apport sur fonds propres (référence obligatoire) ou prélèvement
/// d'honoraires (référence facultative) sur le compte de tiers.
class const TrustMovementSheet({
  super.key,
  required final String title,
  required final String currency,
  required final DateTime today,
  required final bool referenceRequired,
  final String amountLabel = 'Montant',
}) extends StatefulWidget {
  @override
  State<TrustMovementSheet> createState() => _TrustMovementSheetState();
}

class _TrustMovementSheetState() extends State<TrustMovementSheet> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  late DateTime _date = widget.today;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  String? _validateReference(String? value) {
    final reference = value?.trim() ?? '';
    if (reference.isEmpty) {
      return widget.referenceRequired ? 'Référence obligatoire' : null;
    }
    if (widget.referenceRequired && reference.length < 3) {
      return '3 caractères au moins';
    }
    if (reference.length > 64 || !bankReferencePattern.hasMatch(reference)) {
      return 'Lettres, chiffres et . _ / - seulement';
    }
    return null;
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    final minor = AmountField.read(_amount, widget.currency);
    if (minor == null) return;
    Navigator.of(context).pop(
      TrustMovementCommand(
        amountMinor: minor,
        executedOn: _date,
        reference: _reference.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: FormSheet(
      title: widget.title,
      onSubmit: _submit,
      children: [
        AmountField(
          controller: _amount,
          currency: widget.currency,
          label: widget.amountLabel,
        ),
        DateField(
          label: 'Date de l’opération bancaire',
          value: _date,
          firstDate: DateTime(2000),
          lastDate: widget.today,
          onChanged: (date) => setState(() => _date = date),
        ),
        AppTextField(
          label: widget.referenceRequired
              ? 'Référence bancaire'
              : 'Référence bancaire (facultatif)',
          placeholder: 'Ex. : VIR-2026-1121',
          controller: _reference,
          maxLength: 64,
          validator: _validateReference,
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../models/commands.dart';

/// Approbation d'un nouveau compte de reversement : l'IBAN et le titulaire
/// sont ressaisis pour être comparés par le serveur à ceux de la demande.
class const ApproveSheet({super.key, required final String? bankLast4})
    extends StatefulWidget {
  @override
  State<ApproveSheet> createState() => _ApproveSheetState();
}

class _ApproveSheetState() extends State<ApproveSheet> {
  final _iban = TextEditingController();
  final _holder = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _iban.dispose();
    _holder.dispose();
    super.dispose();
  }

  void _submit() {
    final iban = _iban.text.replaceAll(RegExp(r'\s'), '').toUpperCase();
    final holder = _holder.text.trim();
    if (!RegExp(r'^[A-Z]{2}\d{2}[A-Z0-9]{10,30}$').hasMatch(iban)) {
      setState(() => _error = 'Saisissez l’IBAN complet de la demande.');
      return;
    }
    if (holder.isEmpty || holder.length > 200) {
      setState(() => _error = 'Saisissez le titulaire du compte.');
      return;
    }
    Navigator.of(context).pop(ApproveCommand(iban: iban, holderName: holder));
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Approuver le nouveau compte',
    error: _error,
    submitLabel: 'Continuer',
    onSubmit: _submit,
    children: [
      Text(
        widget.bankLast4 == null
            ? 'Ressaisissez l’IBAN et le titulaire figurant sur la pièce '
                  'justificative.'
            : 'Ressaisissez l’IBAN (se terminant par ${widget.bankLast4}) et '
                  'le titulaire figurant sur la pièce justificative.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      AppTextField(
        label: 'IBAN',
        placeholder: 'Ex. : FR76 3000 6000 0112 3456 7890 189',
        controller: _iban,
        maxLength: 42,
        textInputAction: TextInputAction.next,
      ),
      AppTextField(
        label: 'Titulaire du compte',
        placeholder: 'Ex. : Mme Claire Martin',
        controller: _holder,
        maxLength: 200,
      ),
    ],
  );
}

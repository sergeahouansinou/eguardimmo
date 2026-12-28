import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../forms/select_field.dart';
import '../../widgets/amount_field.dart';
import '../models/commands.dart';
import '../models/owner_funds_enums.dart';
import '../models/payouts_overview.dart';

/// Pose d'une retenue. Le mandant est fixé ([mandant]) ou choisi parmi
/// [choices] ; la devise est celle du serveur.
class const HoldSheet({
  super.key,
  required final String currency,
  final MandantRef? mandant,
  final List<MandantRef> choices = const [],
}) extends StatefulWidget {
  @override
  State<HoldSheet> createState() => _HoldSheetState();
}

class _HoldSheetState() extends State<HoldSheet> {
  final _amount = TextEditingController();
  final _comment = TextEditingController();
  late MandantRef? _mandant = widget.mandant;
  HoldKind _kind = HoldKind.full;
  HoldReason _reason = HoldReason.dispute;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _comment.dispose();
    super.dispose();
  }

  void _submit() {
    final mandant = _mandant;
    if (mandant == null) {
      setState(() => _error = 'Choisissez un mandant.');
      return;
    }
    int? minor;
    if (_kind == HoldKind.reserve) {
      minor = AmountField.read(_amount, widget.currency);
      if (minor == null || minor <= 0) {
        setState(() => _error = 'Saisissez le montant de la réserve.');
        return;
      }
    }
    Navigator.of(context).pop(
      HoldCommand(
        mandantId: mandant.id,
        kind: _kind,
        amountMinor: minor,
        reason: _reason,
        comment: _comment.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Poser une retenue',
    error: _error,
    onSubmit: _submit,
    children: [
      if (widget.mandant == null)
        SelectField<String>(
          label: 'Mandant',
          value: _mandant?.id,
          onChanged: (id) => setState(
            () => _mandant = widget.choices.firstWhere((c) => c.id == id),
          ),
          options: [
            for (final choice in widget.choices)
              SelectOption(value: choice.id, label: choice.name),
          ],
        )
      else
        Text(widget.mandant!.name),
      ChoiceWrap(
        children: [
          for (final kind in HoldKind.values)
            AppChoiceChip(
              label: kind.label,
              selected: kind == _kind,
              onSelected: () => setState(() => _kind = kind),
            ),
        ],
      ),
      if (_kind == HoldKind.reserve)
        AmountField(
          controller: _amount,
          currency: widget.currency,
          label: 'Montant réservé',
        ),
      SelectField<HoldReason>(
        label: 'Motif',
        value: _reason,
        onChanged: (reason) => setState(() => _reason = reason!),
        options: [
          for (final reason in HoldReason.placeable)
            SelectOption(value: reason, label: reason.label),
        ],
      ),
      AppTextField(
        label: 'Commentaire (facultatif)',
        placeholder: 'Ex. : litige sur les travaux du 3e étage',
        controller: _comment,
        maxLines: 2,
        maxLength: 500,
      ),
    ],
  );
}

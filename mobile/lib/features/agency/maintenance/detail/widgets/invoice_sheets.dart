import 'package:flutter/material.dart';

import '../../../../../core/utils/amount_input.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../forms/select_field.dart';
import '../models/detail_commands.dart';
import '../models/invoice.dart';
import 'date_field.dart';

class const AllocationSheet({
  super.key,
  required final InterventionInvoice invoice,
}) extends StatefulWidget {
  @override
  State<AllocationSheet> createState() => _AllocationSheetState();
}

class _AllocationSheetState() extends State<AllocationSheet> {
  late final _share = TextEditingController(
    text: AmountInput.editable(
      widget.invoice.toAllocate.minor,
      widget.invoice.totalGross.currency,
    ),
  );
  final _wear = TextEditingController();
  final _note = TextEditingController();
  AllocationTarget _target = AllocationTarget.owner;
  String? _error;

  @override
  void dispose() {
    _share.dispose();
    _wear.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final currency = widget.invoice.totalGross.currency;
    final share = AmountInput.parseMinor(_share.text, currency);
    if (share == null || share < 1) {
      setState(() => _error = 'Saisissez la part à imputer en $currency.');
      return;
    }
    if (share > widget.invoice.toAllocate.minor) {
      setState(
        () => _error =
            'La part dépasse le reste à imputer (${widget.invoice.toAllocate.text}).',
      );
      return;
    }
    final wearText = _wear.text.trim();
    final wear = wearText.isEmpty ? 0 : int.tryParse(wearText);
    if (wear == null || wear < 0 || wear > 10000) {
      setState(() => _error = 'Vétusté : entier de 0 à 10 000 points de base.');
      return;
    }
    Navigator.of(context).pop(
      AllocationCommand(
        target: _target,
        share: share,
        wearBasisPoints: wear,
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = widget.invoice.totalGross.currency;
    return FormSheet(
      title: 'Imputer la facture ${widget.invoice.number}',
      error: _error,
      onSubmit: _submit,
      children: [
        Text('Reste à imputer : ${widget.invoice.toAllocate.text}'),
        SelectField<AllocationTarget>(
          label: 'Imputer à',
          value: _target,
          options: [
            for (final target in AllocationTarget.values)
              SelectOption(value: target, label: target.label),
          ],
          onChanged: (target) => setState(() => _target = target ?? _target),
        ),
        AppTextField(
          label: 'Part TTC imputée ($currency)',
          placeholder: 'Ex. : 150',
          controller: _share,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        AppTextField(
          label: 'Vétusté en points de base (facultatif)',
          placeholder: '1 % = 100 points. Ex. : 2000',
          controller: _wear,
          keyboardType: TextInputType.number,
        ),
        AppTextField(
          label: 'Note (facultative)',
          placeholder: 'Ex. : part à la charge du propriétaire',
          controller: _note,
          maxLines: 2,
          maxLength: 300,
        ),
      ],
    );
  }
}

class const PaymentSheet({
  super.key,
  required final InterventionInvoice invoice,
}) extends StatefulWidget {
  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState() extends State<PaymentSheet> {
  late final _amount = TextEditingController(
    text: AmountInput.editable(
      widget.invoice.outstanding.minor,
      widget.invoice.totalGross.currency,
    ),
  );
  final _reference = TextEditingController();
  PaymentMethod _method = PaymentMethod.transfer;
  DateTime _paidOn = dayOf(DateTime.now());
  bool _advance = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _submit() {
    final currency = widget.invoice.totalGross.currency;
    final amount = AmountInput.parseMinor(_amount.text, currency);
    if (amount == null || amount < 1) {
      setState(() => _error = 'Saisissez le montant réglé en $currency.');
      return;
    }
    if (amount > widget.invoice.outstanding.minor) {
      setState(
        () => _error =
            'Le montant dépasse le reste dû (${widget.invoice.outstanding.text}).',
      );
      return;
    }
    Navigator.of(context).pop(
      PaymentCommand(
        amount: amount,
        method: _method,
        paidOn: _paidOn,
        reference: _reference.text.trim(),
        ownFundsAdvance: _advance,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;
    final today = dayOf(DateTime.now());
    final first = dayOf(invoice.invoiceOn);
    return FormSheet(
      title: 'Régler la facture ${invoice.number}',
      error: _error,
      onSubmit: _submit,
      children: [
        const InlineMessage(
          message: 'Un règlement exige l’authentification à deux facteurs sur votre compte.',
          tone: PillTone.info,
        ),
        Text('Reste dû : ${invoice.outstanding.text}'),
        AppTextField(
          label: 'Montant réglé (${invoice.totalGross.currency})',
          placeholder: 'Ex. : 150',
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        SelectField<PaymentMethod>(
          label: 'Mode de règlement',
          value: _method,
          options: [
            for (final method in PaymentMethod.values)
              SelectOption(value: method, label: method.label),
          ],
          onChanged: (method) => setState(() => _method = method ?? _method),
        ),
        DateField(
          label: 'Date du règlement',
          value: _paidOn,
          firstDate: first.isAfter(today) ? today : first,
          lastDate: today,
          onChanged: (date) => setState(() => _paidOn = date ?? _paidOn),
        ),
        AppTextField(
          label: 'Référence (facultative)',
          placeholder: 'Ex. : numéro de virement',
          controller: _reference,
          maxLength: 120,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _advance,
          onChanged: (value) => setState(() => _advance = value ?? false),
          title: const Text('Avance sur fonds propres de l’agence'),
        ),
      ],
    );
  }
}

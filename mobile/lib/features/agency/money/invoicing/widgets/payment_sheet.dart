import 'package:flutter/material.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../models/amount_parser.dart';
import '../../widgets/amount_field.dart';
import '../../widgets/date_field.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_enums.dart';
import '../models/payment_credit_input.dart';

typedef PaymentSubmit = Future<WriteResult> Function(PaymentInput input);

/// Enregistre un règlement reçu : la feuille reste ouverte tant que le
/// serveur n'a pas confirmé, ses refus s'affichent sous les champs.
Future<bool> showPaymentSheet(
  BuildContext context, {
  required InvoiceDetail invoice,
  required DateTime today,
  required PaymentSubmit submit,
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (_) =>
          _PaymentSheet(invoice: invoice, today: today, submit: submit),
    ) ??
    false;

class const _PaymentSheet({
  required final InvoiceDetail invoice,
  required final DateTime today,
  required final PaymentSubmit submit,
}) extends StatefulWidget {
  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState() extends State<_PaymentSheet> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  PaymentMethod _method = PaymentMethod.transfer;
  late DateTime _paidOn = widget.today;
  String? _error;
  Map<String, List<String>> _fieldErrors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  String? _field(String key) => _fieldErrors[key]?.firstOrNull;

  Future<void> _submit() async {
    final currency = widget.invoice.currency;
    final minor = AmountField.read(_amount, currency);
    final outstanding = widget.invoice.outstanding?.minor ?? 0;
    if (minor == null || minor <= 0) {
      return setState(() {
        _error = null;
        _fieldErrors = {
          'amount': [
            _amount.text.trim().isEmpty
                ? 'Montant obligatoire'
                : 'Montant invalide',
          ],
        };
      });
    }
    if (minor > outstanding) {
      return setState(() {
        _error = null;
        _fieldErrors = {
          'amount': ['Le règlement dépasse le reste dû.'],
        };
      });
    }
    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = const {};
    });
    final reference = _reference.text.trim();
    final result = await widget.submit(
      PaymentInput(
        amount: minor,
        method: _method,
        paidOn: _paidOn,
        reference: reference.isEmpty ? null : reference,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(true);
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _busy = false;
          _error = fieldErrors.isEmpty ? message : null;
          _fieldErrors = fieldErrors;
        });
      case WriteIgnored():
        setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;
    final outstanding = invoice.outstanding;
    return FormSheet(
      title: 'Enregistrer un règlement',
      submitLabel: _busy ? 'Enregistrement…' : 'Enregistrer le règlement',
      error: _error,
      onSubmit: () {
        if (!_busy) _submit();
      },
      children: [
        if (outstanding != null)
          KeyValueRow(
            label: 'Reste dû',
            value: outstanding.text,
            emphasized: true,
          ),
        AmountField(
          controller: _amount,
          currency: invoice.currency,
          maxMinor: outstanding?.minor,
          errorText: _field('amount'),
        ),
        if (outstanding != null)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Solder',
              style: AppButtonStyle.ghost,
              onPressed: () => _amount.text = AmountParser.format(
                outstanding.minor,
                currency: invoice.currency,
              ),
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Moyen de paiement',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            ChoiceWrap(
              children: [
                for (final method in PaymentMethod.manual)
                  AppChoiceChip(
                    label: method.label,
                    selected: method == _method,
                    onSelected: () => setState(() => _method = method),
                  ),
              ],
            ),
          ],
        ),
        DateField(
          label: 'Date de réception',
          value: _paidOn,
          lastDate: widget.today,
          errorText: _field('paid_on'),
          onChanged: (day) => setState(() => _paidOn = day),
        ),
        AppTextField(
          label: 'Référence (facultatif)',
          placeholder: 'Ex. VIR-2026-1204',
          controller: _reference,
          maxLength: 120,
          errorText: _field('reference'),
        ),
      ],
    );
  }
}

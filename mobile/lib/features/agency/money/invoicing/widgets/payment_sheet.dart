import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../models/amount_parser.dart';
import '../../widgets/amount_field.dart';
import '../../widgets/date_field.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_enums.dart';
import '../models/payment_credit_input.dart';
import 'choice_parts.dart';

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

  String get _currency => widget.invoice.currency;

  Money get _outstanding => widget.invoice.outstanding ?? Money(0, _currency);

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  String? _field(String key) => _fieldErrors[key]?.firstOrNull;

  void _fill(int minor) => setState(() {
    _amount.text = AmountParser.format(minor, currency: _currency);
    _error = null;
    _fieldErrors = const {};
  });

  Future<void> _submit() async {
    final minor = AmountField.read(_amount, _currency);
    final owed = _outstanding.minor;
    final problem = minor == null || minor <= 0
        ? 'Saisissez un montant supérieur à 0 '
              '(ex. ${AmountParser.format(owed, currency: _currency)}).'
        : minor > owed
        ? 'Le règlement dépasse le reste dû (${_outstanding.text}).'
        : null;
    if (problem != null || minor == null) {
      return setState(() {
        _error = problem;
        _fieldErrors = const {};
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
    final theme = Theme.of(context);
    final p = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Enregistrer un règlement',
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text.rich(
          TextSpan(
            text: 'Reste dû : ',
            children: [
              TextSpan(
                text: _outstanding.text,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: p.onDangerSoft,
                ),
              ),
            ],
          ),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        AmountField(
          controller: _amount,
          currency: _currency,
          errorText: _field('amount'),
        ),
        const SizedBox(height: AppSpacing.sm),
        ChoiceWrap(
          children: [
            AppChoiceChip(
              label: '50 %',
              selected: false,
              onSelected: () => _fill(_outstanding.minor * 50 ~/ 100),
            ),
            AppChoiceChip(
              label: 'Solder · ${_outstanding.text}',
              selected: false,
              onSelected: () => _fill(_outstanding.minor),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Moyen de paiement *', style: theme.textTheme.labelLarge),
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
        const SizedBox(height: AppSpacing.md),
        DateField(
          label: 'Date de réception *',
          value: _paidOn,
          lastDate: widget.today,
          errorText: _field('paid_on'),
          onChanged: (day) => setState(() => _paidOn = day),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Référence',
          placeholder: 'N° de virement, de chèque…',
          controller: _reference,
          maxLength: 120,
          errorText: _field('reference'),
        ),
        if (_error case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message),
        ],
        const SizedBox(height: AppSpacing.md),
        SplitActions(
          left: AppButton(
            label: 'Annuler',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          right: AppButton(
            label: 'Enregistrer',
            expanded: true,
            loading: _busy,
            onPressed: _busy ? null : _submit,
          ),
        ),
      ],
    );
  }
}

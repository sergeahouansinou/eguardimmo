import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../models/amount_parser.dart';
import '../../widgets/choice_select.dart';
import '../models/payment_commands.dart';
import '../models/rent_enums.dart';
import 'reg/reg_controls.dart';
import 'reg/reg_fields.dart';
import 'reg/reg_parts.dart';
import 'reg/reg_style.dart';

typedef PaymentSubmit = Future<WriteResult> Function(NewPayment payment);

Future<bool?> showRecordPaymentSheet(
  BuildContext context, {
  required String leaseId,
  required Money due,
  required Money leaseBalance,
  required PaymentSubmit onSubmit,
}) => showAppSheet<bool>(
  context,
  builder: (_) => _RecordPaymentSheet(
    leaseId: leaseId,
    due: due,
    leaseBalance: leaseBalance,
    onSubmit: onSubmit,
  ),
);

class const _RecordPaymentSheet({
  required final String leaseId,
  required final Money due,
  required final Money leaseBalance,
  required final PaymentSubmit onSubmit,
}) extends StatefulWidget {
  @override
  State<_RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState() extends State<_RecordPaymentSheet> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  PaymentMethod _method = PaymentMethod.transfer;
  late DateTime _date = _today();
  String? _error;
  bool _busy = false;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  String get _currency => widget.due.currency;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  int? get _entered => AmountParser.parse(_amount.text, currency: _currency);

  void _fill(int minor) => setState(() {
    _amount.text = AmountParser.format(minor, currency: _currency);
    _error = null;
  });

  Future<void> _save() async {
    final minor = _entered;
    if (minor == null || minor <= 0) {
      setState(
        () => _error = 'Saisissez un montant supérieur à 0 (ex. 350,00).',
      );
      return;
    }
    if (_date.isAfter(_today())) {
      setState(
        () => _error = 'La date de réception ne peut pas être dans le futur.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onSubmit(
      NewPayment(
        leaseId: widget.leaseId,
        amountMinor: minor,
        method: _method,
        receivedOn: Formatters.isoDate(_date),
        reference: _reference.text.trim(),
      ),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        setState(() {
          _busy = false;
          _error = message;
        });
      case WriteIgnored():
        setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entered = _entered ?? 0;
    final surplus = entered - widget.leaseBalance.minor;
    final symbol = NumberFormat.simpleCurrency(
      locale: Formatters.locale,
      name: _currency,
    ).currencySymbol;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Enregistrer un paiement',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Kvr(label: 'Reste dû', value: widget.due.text, tone: RegTone.danger),
        RegFieldGroup(
          children: [
            RegStackedField(
              label: 'Montant ($symbol)',
              required: true,
              child: RegBoxedInput(
                controller: _amount,
                hint: Formatters.decimalsFor(_currency) > 0 ? '0,00' : '0',
                semanticLabel: 'Montant',
                maxLines: 1,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: Formatters.decimalsFor(_currency) > 0,
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
            ),
          ],
        ),
        RegChips(
          children: [
            RegChip(
              label: 'Solder · ${widget.due.text}',
              onPressed: () => _fill(widget.due.minor),
            ),
            RegChip(
              label: '50 %',
              onPressed: () => _fill(widget.due.minor ~/ 2),
            ),
          ],
        ),
        RegFieldGroup(
          children: [
            RegStackedField(
              label: 'Moyen de paiement',
              required: true,
              child: ChoiceSelect<PaymentMethod>(
                label: 'Moyen de paiement',
                value: _method,
                onChanged: (method) => setState(() => _method = method),
                options: [
                  for (final method in PaymentMethod.recordable)
                    (method, method.label),
                ],
              ),
            ),
            RegStackedField(
              label: 'Date de réception',
              required: true,
              child: RegDateBox(
                value: _date,
                semanticLabel: 'Date de réception',
                firstDate: DateTime(2000),
                lastDate: _today(),
                onChanged: (d) => setState(() => _date = d),
              ),
            ),
            RegStackedField(
              label: 'Référence',
              child: RegBoxedInput(
                controller: _reference,
                hint: 'N° de virement, de chèque…',
                semanticLabel: 'Référence',
                maxLines: 1,
                maxLength: 120,
              ),
            ),
          ],
        ),
        if (surplus > 0)
          RegNote(
            text:
                'Le surplus de ${Formatters.money(surplus, currency: _currency)} sera conservé en avance sur le bail.',
          ),
        if (_error case final message?) RegError(text: message),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: RegButton(
                label: 'Annuler',
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: RegButton(
                label: 'Enregistrer',
                kind: RegButtonKind.primary,
                loading: _busy,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

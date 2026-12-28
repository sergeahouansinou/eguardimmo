import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../forms/select_field.dart';
import '../../models/amount_parser.dart';
import '../../money_route_names.dart';
import '../../widgets/choice_select.dart';
import '../models/new_payment_data.dart';
import '../models/payment_commands.dart';
import '../models/payment_plan.dart';
import '../models/rent_enums.dart';
import '../viewmodels/new_payment_viewmodel.dart';
import '../widgets/new_payment_parts.dart';
import '../widgets/payment_messages.dart';
import '../widgets/reg/dock_bar.dart';
import '../widgets/reg/reg_controls.dart';
import '../widgets/reg/reg_fields.dart';
import '../widgets/reg/reg_parts.dart';
import '../widgets/reg/reg_sheets.dart';
import '../widgets/reg/reg_style.dart';
import '../widgets/rent_text.dart';

class const NewPaymentScreen({super.key, final PaymentTarget? target})
    extends StatefulWidget {
  @override
  State<NewPaymentScreen> createState() => _NewPaymentScreenState();
}

class _Snapshot({
  required final String? leaseId,
  required final String amount,
  required final PaymentMethod method,
  required final String reference,
}) {}

class _NewPaymentScreenState() extends State<NewPaymentScreen> {
  static const _minDate = '2000-01-01';
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _note = TextEditingController();
  String? _leaseId;
  PaymentMethod _method = PaymentMethod.transfer;
  late DateTime _date = _today();
  bool _more = false;
  bool _leaseBad = false;
  bool _amountBad = false;
  bool _dateBad = false;
  String? _formError;
  String? _fillMessage;
  _Snapshot? _undo;
  Map<String, List<String>> _fieldErrors = const {};

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    final target = widget.target;
    _leaseId = target?.leaseId;
    final suggested = target?.suggested;
    if (suggested != null && suggested.minor > 0) {
      _amount.text = AmountParser.format(
        suggested.minor,
        currency: suggested.currency,
      );
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _error(String field) => _fieldErrors[field]?.firstOrNull;

  int? _minor(LeaseChoice? choice) => choice == null
      ? null
      : AmountParser.parse(_amount.text, currency: choice.lease.currency);

  int _missing(LeaseChoice? choice) {
    var missing = 0;
    if (choice == null) missing++;
    if ((_minor(choice) ?? 0) <= 0) missing++;
    return missing;
  }

  void _setAmount(int minor, String currency) => setState(() {
    _amount.text = AmountParser.format(minor, currency: currency);
    _amountBad = false;
    _fieldErrors = const {};
  });

  void _exactBalance(NewPaymentData data) {
    final current = data.byId(_leaseId);
    final choice = current != null && current.hasRest
        ? current
        : data.choices.where((c) => c.hasRest).firstOrNull;
    if (choice == null) return;
    _undo = _Snapshot(
      leaseId: _leaseId,
      amount: _amount.text,
      method: _method,
      reference: _reference.text,
    );
    setState(() {
      _leaseId = choice.lease.id;
      _leaseBad = false;
      _amount.text = AmountParser.format(
        choice.restMinor,
        currency: choice.lease.currency,
      );
      _amountBad = false;
      _fillMessage = 'Solde dû de ${choice.lease.tenantLabel} repris.';
    });
  }

  void _undoFill() {
    final snapshot = _undo;
    if (snapshot == null) return;
    setState(() {
      _leaseId = snapshot.leaseId;
      _amount.text = snapshot.amount;
      _method = snapshot.method;
      _reference.text = snapshot.reference;
      _fillMessage = null;
      _undo = null;
    });
  }

  Future<void> _submit(
    NewPaymentViewModel viewModel,
    NewPaymentData data,
  ) async {
    final choice = data.byId(_leaseId);
    setState(() {
      _formError = null;
      _fieldErrors = const {};
    });
    if (choice == null) {
      setState(() => _leaseBad = true);
      return;
    }
    final minor = _minor(choice);
    if (minor == null || minor <= 0) {
      setState(() => _amountBad = true);
      return;
    }
    if (_date.isAfter(_today()) ||
        Formatters.isoDate(_date).compareTo(_minDate) < 0) {
      setState(() => _dateBad = true);
      return;
    }
    if (_note.text.length > 500) {
      setState(
        () => _formError = 'La note ne peut pas dépasser 500 caractères.',
      );
      return;
    }
    final result = await viewModel.submit(
      NewPayment(
        leaseId: choice.lease.id,
        amountMinor: minor,
        method: _method,
        receivedOn: Formatters.isoDate(_date),
        reference: _reference.text.trim(),
        note: _note.text.trim(),
      ),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        final recorded = viewModel.recorded;
        showRentToast(
          context,
          recorded == null
              ? 'Paiement de ${Formatters.money(minor, currency: choice.lease.currency)} enregistré'
              : paymentConfirmation(recorded),
        );
        Navigator.pop(context, true);
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _formError = message;
          _fieldErrors = fieldErrors;
        });
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewPaymentViewModel>();
    final data = viewModel.state.dataOrNull;
    final missing = data == null ? 0 : _missing(data.byId(_leaseId));
    return SubPageScaffold(
      title: 'Nouveau paiement',
      fallbackRoute: MoneyRoutes.payments,
      footer: data == null
          ? null
          : DockBar(
              lead: missing == 0
                  ? null
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$missing ',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: missing > 1
                                  ? 'champs requis'
                                  : 'champ requis',
                            ),
                          ],
                        ),
                        style: RegText.tertiary(context),
                      ),
                    ),
              primary: DockAction(
                label: 'Enregistrer le paiement',
                icon: RentIcons.addPayment,
                loading: viewModel.busy,
                onPressed: () => _submit(viewModel, data),
              ),
            ),
      body: AsyncBody<NewPaymentData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) => _form(viewModel, data),
      ),
    );
  }

  Widget _form(NewPaymentViewModel viewModel, NewPaymentData data) {
    final choice = data.byId(_leaseId);
    final currency = choice?.lease.currency;
    final minor = _minor(choice) ?? 0;
    final plan = choice != null && minor > 0
        ? PaymentPlan.of(choice.open, minor)
        : const <PlanLine>[];
    final symbol = currency == null
        ? null
        : NumberFormat.simpleCurrency(
            locale: Formatters.locale,
            name: currency,
          ).currencySymbol;
    final amountError = _amountBad
        ? 'Saisissez un montant supérieur à 0 (ex. 350,00).'
        : _error('amount');
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 24),
      children: [
        QuickFillStrip(
          canFill: data.choices.any((c) => c.hasRest),
          onExactBalance: () => _exactBalance(data),
          message: _fillMessage,
          onUndo: _undoFill,
        ),
        const SizedBox(height: 10),
        if (data.truncated)
          const InlineMessage(
            message: 'Liste partielle : tous les baux ne sont pas affichés.',
          ),
        SelectField<String>(
          label: 'Bail *',
          placeholder: 'Choisir le bail',
          value: _leaseId,
          searchFrom: 0,
          errorText: _leaseBad ? 'Choisissez le bail concerné.' : null,
          options: [
            for (final c in data.choices)
              SelectOption(
                value: c.lease.id,
                label: c.lease.tenantLabel,
                hint: RentText.joined([
                  c.lease.unitLabel,
                  c.lease.reference,
                  c.hasRest ? 'Reste ${c.rest.text}' : 'À jour',
                ]),
              ),
          ],
          onChanged: (id) => setState(() {
            _leaseId = id;
            _leaseBad = false;
            _formError = null;
          }),
        ),
        const RegSection(title: 'Détails du paiement'),
        const SizedBox(height: 6),
        RegFieldGroup(
          children: [
            RegStackedField(
              label: symbol == null ? 'Montant' : 'Montant ($symbol)',
              required: true,
              child: RegBoxedInput(
                controller: _amount,
                hint: currency == null || Formatters.decimalsFor(currency) > 0
                    ? '0,00'
                    : '0',
                semanticLabel: 'Montant',
                maxLines: 1,
                keyboardType: TextInputType.numberWithOptions(
                  decimal:
                      currency == null || Formatters.decimalsFor(currency) > 0,
                ),
                invalid: _amountBad || _error('amount') != null,
                onChanged: (_) => setState(() {
                  _amountBad = false;
                  _fieldErrors = const {};
                }),
              ),
            ),
            if (choice != null && choice.hasRest)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: RegChips(
                  children: [
                    for (final percent in const [25, 50, 75])
                      RegChip(
                        label: '$percent %',
                        onPressed: () => _setAmount(
                          choice.restMinor * percent ~/ 100,
                          choice.lease.currency,
                        ),
                      ),
                    RegChip(
                      label: 'Solder · ${choice.rest.text}',
                      onPressed: () =>
                          _setAmount(choice.restMinor, choice.lease.currency),
                    ),
                  ],
                ),
              ),
            if (plan.isNotEmpty && currency != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: PlanPreview(
                  lines: plan,
                  currency: currency,
                  format: (value) =>
                      Formatters.money(value, currency: currency),
                ),
              ),
            if (amountError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: RegError(text: amountError),
              ),
            RegStackedField(
              label: 'Moyen de paiement',
              required: true,
              error: _error('method'),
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
              error: _dateBad
                  ? 'La date ne peut pas être postérieure à aujourd’hui (${Formatters.dateLong(_today())}).'
                  : _error('received_on'),
              child: RegDateBox(
                value: _date,
                semanticLabel: 'Date de réception',
                invalid: _dateBad,
                firstDate: DateTime(2000),
                lastDate: _today(),
                onChanged: (d) => setState(() {
                  _date = d;
                  _dateBad = false;
                }),
              ),
            ),
            if (_more) ...[
              RegStackedField(
                label: 'Référence',
                error: _error('reference'),
                child: RegBoxedInput(
                  controller: _reference,
                  hint: 'N° de virement, de chèque…',
                  semanticLabel: 'Référence',
                  maxLines: 1,
                  maxLength: 120,
                ),
              ),
              RegStackedField(
                label: 'Note',
                error: _error('note'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    RegBoxedInput(
                      controller: _note,
                      hint: 'Note interne (optionnelle)',
                      semanticLabel: 'Note',
                      invalid: _note.text.length > 500,
                      onChanged: (_) => setState(() {}),
                    ),
                    Text(
                      '${_note.text.length} / 500',
                      textAlign: TextAlign.end,
                      style: RegText.tertiary(context),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        if (_formError case final message?) ...[
          const SizedBox(height: AppSpacing.sm),
          RegError(text: message),
        ],
        if (!_more)
          Align(
            alignment: Alignment.centerLeft,
            child: RegButton(
              label: 'Ajouter des détails · 2 champs facultatifs',
              icon: RentIcons.addDetails,
              kind: RegButtonKind.text,
              onPressed: () => setState(() => _more = true),
            ),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/amount_parser.dart';
import '../../money_route_names.dart';
import '../../widgets/amount_field.dart';
import '../../widgets/date_field.dart';
import '../models/lease_rent.dart';
import '../models/payment_commands.dart';
import '../models/rent_enums.dart';
import '../models/rent_payment.dart';
import '../rent_route_names.dart';
import '../services/rent_read_service.dart';
import '../viewmodels/lease_search_viewmodel.dart';
import '../viewmodels/record_payment_viewmodel.dart';
import '../widgets/lease_search_sheet.dart';

class const RecordPaymentScreen({super.key, final PaymentTarget? target})
    extends StatefulWidget {
  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState() extends State<RecordPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _note = TextEditingController();
  PaymentMethod _method = PaymentMethod.transfer;
  late DateTime _date = _today();
  String? _message;
  Map<String, List<String>> _errors = const {};

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    final suggested = widget.target?.suggested;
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

  String? _error(String field) => _errors[field]?.firstOrNull;

  Future<void> _chooseLease(RecordPaymentViewModel viewModel) async {
    final search = LeaseSearchViewModel(
      context.read<RentReadService>(),
      viewModel.organization,
    );
    final lease = await pickLease(context, search);
    search.dispose();
    if (lease == null || !mounted) return;
    _amount.clear();
    setState(() {
      _message = null;
      _errors = const {};
    });
    await viewModel.chooseLease(lease.id);
  }

  Future<void> _submit(
    RecordPaymentViewModel viewModel,
    PaymentFormData data,
  ) async {
    if (!_formKey.currentState!.validate()) return;
    final minor = AmountField.read(_amount, data.lease.currency);
    if (minor == null) return;
    setState(() {
      _message = null;
      _errors = const {};
    });
    final result = await viewModel.submit(
      NewPayment(
        leaseId: data.lease.id,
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_confirmation(recorded))));
        if (recorded == null) {
          Navigator.pop(context);
        } else {
          await Navigator.pushReplacementNamed<Object?, Object?>(
            context,
            RentRoutes.payment,
            arguments: ResourceArgs(recorded.id),
          );
        }
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _message = message;
          _errors = fieldErrors;
        });
      case WriteIgnored():
        break;
    }
  }

  String _confirmation(RentPayment? recorded) {
    if (recorded == null) return 'Paiement enregistré.';
    final issued = recorded.receipts.values
        .where((state) => state == ReceiptState.issued)
        .length;
    final onDemand = recorded.receipts.values.any(
      (state) => state == ReceiptState.onDemand,
    );
    final receipts = issued > 0
        ? ' · $issued quittance${issued > 1 ? 's' : ''} émise${issued > 1 ? 's' : ''}'
        : onDemand
        ? ' · quittance sur demande'
        : '';
    return 'Paiement de ${recorded.amount.text} enregistré$receipts.';
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RecordPaymentViewModel>();
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Nouveau paiement',
      fallbackRoute: MoneyRoutes.payments,
      footer: data == null
          ? null
          : AppButton(
              label: 'Enregistrer le paiement',
              expanded: true,
              loading: viewModel.busy,
              onPressed: () => _submit(viewModel, data),
            ),
      body: viewModel.leaseId == null
          ? _ChooseLease(onChoose: () => _chooseLease(viewModel))
          : AsyncBody<PaymentFormData?>(
              state: viewModel.state,
              onRetry: viewModel.load,
              builder: (context, form) => form == null
                  ? const SizedBox.shrink()
                  : _form(viewModel, form),
            ),
    );
  }

  Widget _form(RecordPaymentViewModel viewModel, PaymentFormData data) {
    final currency = data.lease.currency;
    final suggested = widget.target?.suggested ?? data.balance.balance;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          if (_message case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          const SectionLabel(title: 'Bail'),
          RuledFacts(
            children: [
              KeyValueRow(label: 'Locataire', value: data.lease.tenantLabel),
              KeyValueRow(label: 'Bail', value: data.lease.reference),
              if (widget.target?.context case final target?)
                KeyValueRow(label: 'Échéance visée', value: target),
              KeyValueRow(
                label: 'Reste dû',
                value: data.balance.balance.text,
                tone: data.balance.balance.isZero
                    ? PillTone.success
                    : PillTone.danger,
              ),
              if (!data.balance.advance.isZero)
                KeyValueRow(label: 'Avance', value: data.balance.advance.text),
            ],
          ),
          if (widget.target == null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _chooseLease(viewModel),
                child: const Text('Changer de bail'),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          AmountField(
            controller: _amount,
            currency: currency,
            errorText: _error('amount'),
          ),
          if (suggested.minor > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(
                  () => _amount.text = AmountParser.format(
                    suggested.minor,
                    currency: suggested.currency,
                  ),
                ),
                child: Text('Solder · ${suggested.text}'),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text('Moyen', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          ChoiceWrap(
            children: [
              for (final method in PaymentMethod.recordable)
                AppChoiceChip(
                  label: method.label,
                  selected: _method == method,
                  onSelected: () => setState(() => _method = method),
                ),
            ],
          ),
          if (_error('method') case final error?)
            Text(error, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.lg),
          DateField(
            label: 'Date de réception',
            value: _date,
            firstDate: DateTime(2000),
            lastDate: _today(),
            errorText: _error('received_on'),
            onChanged: (date) => setState(() => _date = date),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Référence (facultatif)',
            placeholder: 'Ex. VIR-2026-0412',
            controller: _reference,
            maxLength: 120,
            errorText: _error('reference'),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Note (facultatif)',
            placeholder: 'Ex. Acompte de décembre',
            controller: _note,
            maxLines: 2,
            maxLength: 500,
            errorText: _error('note'),
          ),
          const SizedBox(height: AppSpacing.lg),
          const InlineMessage(
            message: 'Le paiement est imputé sur les échéances les plus anciennes d’abord ; le surplus est conservé en avance sur le bail. Les quittances des échéances soldées sont émises automatiquement (sur demande pour un chèque).',
            tone: PillTone.info,
          ),
        ],
      ),
    );
  }
}

class const _ChooseLease({required final VoidCallback onChoose})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSpacing.screenGutter),
    children: [
      Text(
        'Choisissez le bail dont le locataire a payé : le reste dû et la devise en découlent.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: AppSpacing.lg),
      AppButton(label: 'Choisir un bail', expanded: true, onPressed: onChoose),
    ],
  );
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/amount_parser.dart';
import '../../money_route_names.dart';
import '../models/bank_enums.dart';
import '../models/bank_rule.dart';
import '../viewmodels/rules_viewmodels.dart';
import '../widgets/banking_common.dart';

class const RuleFormScreen({super.key, final BankRule? rule})
    extends StatefulWidget {
  @override
  State<RuleFormScreen> createState() => _RuleFormScreenState();
}

class _RuleFormScreenState() extends State<RuleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.rule?.name);
  late final _label = TextEditingController(text: widget.rule?.labelContains);
  late final _code = TextEditingController(text: widget.rule?.transactionCode);
  final _min = TextEditingController();
  final _max = TextEditingController();
  late RuleAction _action =
      widget.rule?.action ?? RuleAction.suggestBankCharges;
  late bool _strong = widget.rule?.strong ?? false;
  late bool _active = widget.rule?.active ?? true;
  late Direction? _direction = widget.rule?.direction;
  late String? _leaseId = widget.rule?.targetLeaseId;
  late IgnoreReason? _reason = widget.rule?.ignoreReason;
  bool _amountsLoaded = false;
  String? _error;
  Map<String, List<String>> _fieldErrors = const {};

  @override
  void dispose() {
    _name.dispose();
    _label.dispose();
    _code.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  String? _field(String key) => _fieldErrors[key]?.firstOrNull;

  void _loadAmounts(String currency) {
    if (_amountsLoaded) return;
    _amountsLoaded = true;
    final rule = widget.rule;
    if (rule?.amountMin != null) {
      _min.text = AmountParser.format(rule!.amountMin!, currency: currency);
    }
    if (rule?.amountMax != null) {
      _max.text = AmountParser.format(rule!.amountMax!, currency: currency);
    }
  }

  Future<void> _submit(RuleFormViewModel viewModel, String currency) async {
    if (!_formKey.currentState!.validate()) return;
    final min = _min.text.trim().isEmpty
        ? null
        : AmountParser.parse(_min.text, currency: currency);
    final max = _max.text.trim().isEmpty
        ? null
        : AmountParser.parse(_max.text, currency: currency);
    if ((_min.text.trim().isNotEmpty && min == null) ||
        (_max.text.trim().isNotEmpty && max == null)) {
      setState(() => _error = 'Un des montants est invalide.');
      return;
    }
    if (_action == RuleAction.suggestLease && _leaseId == null) {
      setState(() => _error = 'Choisissez le bail à proposer.');
      return;
    }
    if (_action == RuleAction.suggestIgnore && _reason == null) {
      setState(() => _error = 'Choisissez le motif d’exclusion.');
      return;
    }
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    final result = await viewModel.save(
      BankRuleDraft(
        name: _name.text,
        action: _action,
        strong: _strong,
        active: _active,
        labelContains: _label.text,
        transactionCode: _code.text,
        amountMin: min,
        amountMax: max,
        direction: _direction,
        targetLeaseId: _leaseId,
        ignoreReason: _reason,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showSnack(context, 'Règle enregistrée.');
        Navigator.pop(context);
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _error = message;
          _fieldErrors = fieldErrors;
        });
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RuleFormViewModel>();
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: widget.rule == null ? 'Nouvelle règle' : 'Modifier la règle',
      fallbackRoute: MoneyRoutes.bankLines,
      footer: data == null
          ? null
          : AppButton(
              label: 'Enregistrer la règle',
              expanded: true,
              loading: viewModel.busy,
              onPressed: () => _submit(viewModel, data.currency),
            ),
      body: AsyncBody<RuleFormData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) {
          _loadAmounts(data.currency);
          return _form(data);
        },
      ),
    );
  }

  Widget _form(RuleFormData data) {
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              AppTextField(
                label: 'Nom de la règle',
                placeholder: 'Ex. Frais de tenue de compte',
                controller: _name,
                errorText: _field('name'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Champ obligatoire' : null,
              ),
              AppTextField(
                label: 'Le libellé contient',
                placeholder: 'Ex. FRAIS TENUE DE COMPTE',
                controller: _label,
                errorText: _field('label_contains'),
              ),
              AppTextField(
                label: 'Code opération',
                placeholder: 'Ex. PMNT',
                controller: _code,
                errorText: _field('transaction_code'),
              ),
              Text('Sens', style: theme.textTheme.labelLarge),
              ChoiceWrap(
                children: [
                  AppChoiceChip(
                    label: 'Tous',
                    selected: _direction == null,
                    onSelected: () => setState(() => _direction = null),
                  ),
                  AppChoiceChip(
                    label: 'Encaissements',
                    selected: _direction == Direction.credit,
                    onSelected: () =>
                        setState(() => _direction = Direction.credit),
                  ),
                  AppChoiceChip(
                    label: 'Décaissements',
                    selected: _direction == Direction.debit,
                    onSelected: () =>
                        setState(() => _direction = Direction.debit),
                  ),
                ],
              ),
              AppTextField(
                label: 'Montant minimum (${data.currency})',
                placeholder: 'Ex. 100,00',
                controller: _min,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                errorText: _field('amount_min'),
              ),
              AppTextField(
                label: 'Montant maximum (${data.currency})',
                placeholder: 'Ex. 5000,00',
                controller: _max,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                errorText: _field('amount_max'),
              ),
              Text('Action proposée', style: theme.textTheme.labelLarge),
              ChoiceWrap(
                children: [
                  for (final action in RuleAction.values)
                    AppChoiceChip(
                      label: action.label,
                      selected: _action == action,
                      onSelected: () => setState(() => _action = action),
                    ),
                ],
              ),
              if (_action == RuleAction.suggestLease) ...[
                Text('Bail à proposer', style: theme.textTheme.labelLarge),
                if (data.leases.isEmpty)
                  const InlineMessage(message: 'Aucun bail en cours.')
                else
                  ChoiceWrap(
                    children: [
                      for (final lease in data.leases)
                        AppChoiceChip(
                          label: lease.tenantNames.isEmpty
                              ? lease.reference
                              : '${lease.reference} · ${lease.tenantNames.first}',
                          selected: _leaseId == lease.id,
                          onSelected: () => setState(() => _leaseId = lease.id),
                        ),
                    ],
                  ),
              ],
              if (_action == RuleAction.suggestIgnore) ...[
                Text('Motif', style: theme.textTheme.labelLarge),
                ChoiceWrap(
                  children: [
                    for (final reason in IgnoreReason.values)
                      AppChoiceChip(
                        label: reason.label,
                        selected: _reason == reason,
                        onSelected: () => setState(() => _reason = reason),
                      ),
                  ],
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Suggestion sûre'),
                subtitle: const Text(
                  'Une suggestion sûre peut être acceptée en lot.',
                ),
                value: _strong,
                onChanged: (value) => setState(() => _strong = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Règle active'),
                value: _active,
                onChanged: (value) => setState(() => _active = value),
              ),
              if (_error case final message?) InlineMessage(message: message),
            ],
          ),
        ],
      ),
    );
  }
}

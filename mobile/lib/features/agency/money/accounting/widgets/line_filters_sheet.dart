import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/services/api_exception.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../forms/select_field.dart';
import '../../../properties/widgets/multi_select_field.dart';
import '../../../services/agency_service.dart';
import '../../models/amount_parser.dart';
import '../../widgets/amount_field.dart';
import '../models/accounting_labels.dart';
import '../models/ledger_account.dart';
import '../models/line_filters.dart';
import '../services/accounting_service.dart';
import '../viewmodels/accounting_loader.dart';
import 'account_picker_sheet.dart';
import 'filter_row.dart';
import 'lease_picker_sheet.dart';
import 'party_picker_sheet.dart';
import 'period_sheet.dart';

class const LineFilterSources({
  required final AccountingService accounting,
  required final AgencyService agency,
  required final String organization,
}) {}

Future<LineFilters?> showLineFiltersSheet(
  BuildContext context, {
  required LineFilters filters,
  required LineFilterSources sources,
  DateTime? today,
}) => showAppSheet<LineFilters>(
  context,
  builder: (_) => _LineFiltersForm(
    filters: filters,
    sources: sources,
    today: today ?? DateTime.now(),
  ),
);

class const _LineFiltersForm({
  required final LineFilters filters,
  required final LineFilterSources sources,
  required final DateTime today,
}) extends StatefulWidget {
  @override
  State<_LineFiltersForm> createState() => _LineFiltersFormState();
}

class _LineFiltersFormState() extends State<_LineFiltersForm> {
  final _form = GlobalKey<FormState>();
  final _query = TextEditingController();
  final _min = TextEditingController();
  final _max = TextEditingController();
  late LineFilters _filters = widget.filters;
  List<LedgerAccount>? _accounts;
  String? _error;

  String get _currency => _filters.currency;

  @override
  void initState() {
    super.initState();
    _query.text = _filters.query;
    final min = _filters.amountMin;
    final max = _filters.amountMax;
    if (min != null) _min.text = AmountParser.format(min, currency: _currency);
    if (max != null) _max.text = AmountParser.format(max, currency: _currency);
    if (_filters.accountId != null) unawaited(_loadAccounts());
  }

  Future<List<LedgerAccount>?> _loadAccounts() async {
    try {
      return _accounts ??= await widget.sources.accounting.accounts(
        widget.sources.organization,
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = AccountingLoader.describe(error));
      return null;
    } finally {
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  Future<void> _pickPeriod() async {
    final range = await showPeriodSheet(
      context,
      from: _filters.from ?? DateTime(widget.today.year),
      to: _filters.to ?? widget.today,
    );
    if (range != null) {
      setState(
        () => _filters = _filters.copyWith(from: range.from, to: range.to),
      );
    }
  }

  Future<void> _pickAccount() async {
    final accounts = await _loadAccounts();
    if (accounts == null || !mounted) return;
    final account = await showAccountPicker(
      context,
      accounts: accounts,
      currency: _currency,
      selectedId: _filters.accountId,
    );
    if (account != null) {
      setState(() {
        _error = null;
        _filters = _filters.copyWith(accountId: account.id, clearParty: true);
      });
    }
  }

  Future<void> _pickParty() async {
    final account = _filters.accountId;
    if (account == null) return;
    final choice = await showPartyPicker(
      context,
      service: widget.sources.accounting,
      organization: widget.sources.organization,
      account: account,
      currency: _currency,
    );
    if (choice == null) return;
    setState(() {
      _filters = choice.party == null
          ? _filters.copyWith(clearParty: true)
          : _filters.copyWith(partyId: choice.party!.id);
    });
  }

  Future<void> _pickLease() async {
    final lease = await showLeasePicker(
      context,
      service: widget.sources.agency,
      organization: widget.sources.organization,
    );
    if (lease != null) {
      setState(() => _filters = _filters.copyWith(leaseId: lease.id));
    }
  }

  Future<void> _pickJournals() => showMultiSelectSheet<String>(
    context,
    title: 'Journaux',
    options: [
      for (final entry in AccountingLabels.journals.entries)
        SelectOption(value: entry.key, label: entry.value),
    ],
    selected: _filters.journals,
    onToggle: (key) => setState(() {
      final next = {..._filters.journals};
      if (!next.remove(key)) next.add(key);
      _filters = _filters.copyWith(journals: next);
    }),
  );

  String _journalsTitle() {
    final chosen = [
      for (final entry in AccountingLabels.journals.entries)
        if (_filters.journals.contains(entry.key)) entry.value,
    ];
    return chosen.isEmpty ? 'Tous les journaux' : chosen.join(', ');
  }

  void _apply() {
    if (!(_form.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _filters.copyWith(
        query: _query.text.trim(),
        amountMin: AmountField.read(_min, _currency),
        amountMax: AmountField.read(_max, _currency),
        replaceAmounts: true,
      ),
    );
  }

  void _reset() => setState(() {
    _filters = LineFilters(currency: _currency);
    _query.clear();
    _min.clear();
    _max.clear();
  });

  @override
  Widget build(BuildContext context) {
    final from = _filters.from;
    final to = _filters.to;
    return Form(
      key: _form,
      child: FormSheet(
        title: 'Filtres des lignes',
        submitLabel: 'Appliquer',
        error: _error,
        onSubmit: _apply,
        children: [
          RuledGroup(
            children: [
              FilterRow(
                label: 'Période',
                value: from == null || to == null
                    ? 'Toutes les dates'
                    : rangeText(from, to),
                onTap: _pickPeriod,
              ),
              FilterRow(
                label: 'Compte',
                value: _filters.accountId == null
                    ? 'Tous les comptes'
                    : _accountTitle(),
                onTap: _pickAccount,
              ),
              if (_filters.accountId != null)
                FilterRow(
                  label: 'Tiers',
                  value: _filters.partyId == null ? 'Tous' : 'Tiers choisi',
                  onTap: _pickParty,
                ),
              FilterRow(
                label: 'Journaux',
                value: _journalsTitle(),
                onTap: _pickJournals,
              ),
              FilterRow(
                label: 'Bail',
                value: _filters.leaseId == null ? 'Tous' : 'Bail choisi',
                onTap: _pickLease,
              ),
            ],
          ),
          if (from != null ||
              _filters.accountId != null ||
              _filters.leaseId != null)
            ActionClear(
              onClear: () => setState(() {
                _filters = _filters.copyWith(
                  clearPeriod: true,
                  clearAccount: true,
                  clearLease: true,
                );
              }),
            ),
          _label('Sens'),
          ChoiceWrap(
            children: [
              AppChoiceChip(
                label: 'Tous',
                selected: _filters.side == null,
                onSelected: () => setState(
                  () => _filters = _filters.copyWith(clearSide: true),
                ),
              ),
              for (final side in SideFilter.values)
                AppChoiceChip(
                  label: side.label,
                  selected: _filters.side == side,
                  onSelected: () =>
                      setState(() => _filters = _filters.copyWith(side: side)),
                ),
            ],
          ),
          AmountField(
            controller: _min,
            currency: _currency,
            label: 'Montant minimum',
            required: false,
          ),
          AmountField(
            controller: _max,
            currency: _currency,
            label: 'Montant maximum',
            required: false,
          ),
          AppTextField(
            label: 'Rechercher sur toutes les lignes',
            placeholder: 'Libellé, pièce, compte ou tiers',
            controller: _query,
            maxLength: 100,
          ),
          SelectField<SearchField>(
            label: 'Chercher dans',
            value: _filters.searchIn,
            onChanged: (field) =>
                setState(() => _filters = _filters.copyWith(searchIn: field)),
            options: [
              for (final field in SearchField.values)
                SelectOption(value: field, label: field.label),
            ],
          ),
          AppButton(
            label: 'Réinitialiser',
            style: AppButtonStyle.ghost,
            onPressed: _reset,
          ),
        ],
      ),
    );
  }

  String _accountTitle() {
    final id = _filters.accountId;
    for (final account in _accounts ?? const <LedgerAccount>[]) {
      if (account.id == id) return account.title;
    }
    return 'Compte choisi';
  }

  Widget _label(String text) =>
      Text(text, style: Theme.of(context).textTheme.labelLarge);
}

class const ActionClear({super.key, required final VoidCallback onClear})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: AppButton(
      label: 'Retirer période, compte et bail',
      style: AppButtonStyle.ghost,
      onPressed: onClear,
    ),
  );
}

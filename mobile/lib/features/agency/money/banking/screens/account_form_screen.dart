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
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../../widgets/date_field.dart';
import '../models/bank_account.dart';
import '../models/bank_enums.dart';
import '../viewmodels/accounts_viewmodels.dart';
import '../widgets/banking_common.dart';
import '../widgets/csv_profile_editor.dart';
import '../widgets/signed_amount_field.dart';

class const AccountFormScreen({super.key, final BankAccount? account})
    extends StatefulWidget {
  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState() extends State<AccountFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.account?.label);
  late final _bank = TextEditingController(text: widget.account?.bankName);
  late final _holder = TextEditingController(text: widget.account?.holderName);
  final _identifier = TextEditingController();
  late final _country = TextEditingController(text: widget.account?.country);
  final _balance = SignedAmountController();
  late final _profile = CsvProfileEditorController(widget.account?.csvProfile);
  LedgerRole _role = LedgerRole.bank;
  IdentifierKind _kind = IdentifierKind.iban;
  DateTime? _from;
  String? _error;
  Map<String, List<String>> _fieldErrors = const {};

  @override
  void dispose() {
    _label.dispose();
    _bank.dispose();
    _holder.dispose();
    _identifier.dispose();
    _country.dispose();
    _balance.dispose();
    _profile.dispose();
    super.dispose();
  }

  String? _field(String key) => _fieldErrors[key]?.firstOrNull;

  BankAccountDraft? _draft(AccountFormViewModel viewModel, String currency) {
    final account = widget.account;
    if (viewModel.mode == AccountFormMode.edit && account != null) {
      return BankAccountDraft(
        label: _label.text,
        bankName: account.bankName,
        holderName: account.holderName,
        identifierKind: account.identifierKind,
        identifier: '',
        country: account.country,
        reconciliationFrom: account.reconciliationFrom,
        openingBalance: account.openingBalance.minor,
        csvProfile: _profile.read(),
      );
    }
    final from = _from;
    final balance = _balance.read(currency);
    if (from == null || balance == null) return null;
    return BankAccountDraft(
      ledgerRole: viewModel.mode == AccountFormMode.create ? _role : null,
      label: _label.text,
      bankName: _bank.text,
      holderName: _holder.text,
      identifierKind: _kind,
      identifier: _identifier.text,
      country: _country.text,
      reconciliationFrom: from,
      openingBalance: balance,
      csvProfile: _profile.read(),
    );
  }

  Future<void> _submit(AccountFormViewModel viewModel, String currency) async {
    final draft = _draft(viewModel, currency);
    final profileError = _profile.validate();
    if (!_formKey.currentState!.validate() || draft == null) {
      setState(() => _error = 'Complétez les champs obligatoires.');
      return;
    }
    if (profileError != null) {
      setState(() => _error = profileError);
      return;
    }
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    final result = await viewModel.save(draft, reauthRunnerOf(context));
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showSnack(context, 'Compte enregistré.');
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
    final viewModel = context.watch<AccountFormViewModel>();
    return SubPageScaffold(
      title: viewModel.mode.title,
      fallbackRoute: MoneyRoutes.bankAccounts,
      footer: viewModel.state.dataOrNull == null
          ? null
          : AppButton(
              label: viewModel.mode.submit,
              expanded: true,
              loading: viewModel.busy,
              onPressed: () => _submit(viewModel, viewModel.state.dataOrNull!),
            ),
      body: AsyncBody<String>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, currency) => _form(viewModel, currency),
      ),
    );
  }

  Widget _form(AccountFormViewModel viewModel, String currency) {
    final mode = viewModel.mode;
    final editing = mode == AccountFormMode.edit;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          if (mode == AccountFormMode.replace)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.md),
              child: InlineMessage(
                message:
                    'Le nouveau compte remplace l’actuel : le suivi du '
                    'précédent s’arrête là où celui-ci commence.',
                tone: PillTone.info,
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              if (mode == AccountFormMode.create) _roleChoice(),
              AppTextField(
                label: 'Nom du compte',
                placeholder: 'Ex. Compte mandants',
                controller: _label,
                errorText: _field('label'),
                validator: _required,
              ),
              AppTextField(
                label: 'Banque',
                placeholder: 'Ex. Banque Île-de-France',
                controller: _bank,
                errorText: _field('bank_name'),
              ),
              if (!editing) ..._identity(currency) else _readOnlyIdentity(),
              const SizedBox(height: AppSpacing.sm),
              CsvProfileEditor(controller: _profile),
              if (_error case final message?) InlineMessage(message: message),
            ],
          ),
        ],
      ),
    );
  }

  Widget _roleChoice() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      Text('Type de compte', style: Theme.of(context).textTheme.labelLarge),
      ChoiceWrap(
        children: [
          for (final role in LedgerRole.values)
            AppChoiceChip(
              label: role.label,
              selected: role == _role,
              onSelected: () => setState(() => _role = role),
            ),
        ],
      ),
    ],
  );

  List<Widget> _identity(String currency) => [
    AppTextField(
      label: 'Titulaire',
      placeholder: 'Ex. Agence Rhône Immo',
      controller: _holder,
      errorText: _field('holder_name'),
      validator: _required,
    ),
    ChoiceWrap(
      children: [
        for (final kind in IdentifierKind.values)
          AppChoiceChip(
            label: kind.label,
            selected: kind == _kind,
            onSelected: () => setState(() => _kind = kind),
          ),
      ],
    ),
    AppTextField(
      label: _kind.label,
      placeholder: _kind == IdentifierKind.iban
          ? 'Ex. FR76 3000 6000 0112 3456 7890 189'
          : 'Numéro de compte',
      controller: _identifier,
      errorText: _field('identifier'),
      validator: _required,
    ),
    AppTextField(
      label: 'Pays (code à 2 lettres)',
      placeholder: 'Ex. FR',
      controller: _country,
      maxLength: 2,
      errorText: _field('country'),
    ),
    DateField(
      label: 'Suivi à partir du',
      value: _from,
      errorText: _field('reconciliation_from'),
      onChanged: (day) => setState(() => _from = day),
    ),
    SignedAmountField(
      controller: _balance,
      currency: currency,
      label: 'Solde bancaire à cette date',
      errorText: _field('opening_bank_balance'),
      onChanged: () => setState(() {}),
    ),
  ];

  Widget _readOnlyIdentity() => Text(
    'L’identifiant, le titulaire et le solde d’ouverture ne se modifient pas : '
    'pour les changer, remplacez le compte.',
    style: Theme.of(context).textTheme.bodySmall,
  );

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Champ obligatoire' : null;
}

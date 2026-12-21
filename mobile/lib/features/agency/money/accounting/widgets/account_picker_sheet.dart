import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/state_message.dart';
import '../models/accounting_labels.dart';
import '../models/ledger_account.dart';

/// Choix d'un compte parmi ceux qui portent des écritures dans la devise.
Future<LedgerAccount?> showAccountPicker(
  BuildContext context, {
  required List<LedgerAccount> accounts,
  required String currency,
  String? selectedId,
}) => showAppSheet<LedgerAccount>(
  context,
  builder: (_) => AccountPicker(
    accounts: [
      for (final account in accounts)
        if (account.balanceIn(currency) != null) account,
    ],
    selectedId: selectedId,
    currency: currency,
  ),
);

class const AccountPicker({
  super.key,
  required final List<LedgerAccount> accounts,
  required final String currency,
  final String? selectedId,
}) extends StatefulWidget {
  @override
  State<AccountPicker> createState() => _AccountPickerState();
}

class _AccountPickerState() extends State<AccountPicker> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<LedgerAccount> get _shown {
    final terms = ListDisplaySpec.fold(
      _search.text.trim(),
    ).split(RegExp(r'\s+'))..removeWhere((term) => term.isEmpty);
    return [
      for (final account in widget.accounts)
        if (terms.every(
          ListDisplaySpec.fold(
            '${account.code} ${account.label} ${AccountingLabels.accountRole(account.role)}',
          ).contains,
        ))
          account,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Compte', style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Rechercher',
          placeholder: 'Code ou nom, ex. 2000 ou créances',
          controller: _search,
          textInputAction: TextInputAction.search,
          suffix: const Icon(Icons.search_rounded),
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const SizedBox(
            height: 160,
            child: StateMessage(message: 'Aucun compte ne correspond.'),
          )
        else
          RuledGroup(
            children: [
              for (final account in shown)
                RegisterRow(
                  title: account.title,
                  amount: account.balanceIn(widget.currency)?.text,
                  subtitle: AccountingLabels.accountRole(account.role),
                  note: account.id == widget.selectedId ? 'Sélectionné' : null,
                  onTap: () => Navigator.of(context).pop(account),
                ),
            ],
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../banking_route_names.dart';
import '../models/bank_account.dart';
import '../models/bank_statement.dart';
import '../viewmodels/accounts_viewmodels.dart';
import '../widgets/banking_common.dart';

class const BankAccountScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<BankAccountDetailViewModel>();
    final detail = viewModel.state.dataOrNull;
    final canWrite = canWriteDomain(context, MoneyDomain.bankingAccounts);
    final canImport = canWriteDomain(context, MoneyDomain.banking);
    final account = detail?.account;
    return SubPageScaffold(
      title: account?.label ?? 'Compte bancaire',
      fallbackRoute: MoneyRoutes.bankAccounts,
      footer: account != null && !account.closed && canImport
          ? AppButton(
              label: 'Importer un relevé',
              expanded: true,
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                BankingRoutes.statementImport,
                arguments: ResourceArgs(account.id),
              ).then((_) => viewModel.load()),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<AccountDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, detail) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              _Facts(account: detail.account),
              if (canWrite && !detail.account.closed) ...[
                const SizedBox(height: AppSpacing.md),
                _Actions(account: detail.account, viewModel: viewModel),
              ],
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel(title: 'Relevés importés'),
              if (detail.statements.isEmpty)
                Text(
                  'Aucun relevé importé pour ce compte.',
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                RuledGroup(
                  children: [
                    for (final statement in detail.statements)
                      _StatementRow(statement: statement),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Facts({required final BankAccount account})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RuledFacts(
    children: [
      KeyValueRow(label: 'Type', value: account.ledgerRole.label),
      if (account.bankName case final bank?)
        KeyValueRow(label: 'Banque', value: bank),
      KeyValueRow(label: 'Titulaire', value: account.holderName),
      KeyValueRow(
        label: account.identifierKind.label,
        value: account.maskedIdentifier,
      ),
      KeyValueRow(label: 'Devise', value: account.currency),
      KeyValueRow(
        label: 'Suivi depuis le',
        value: dayText(account.reconciliationFrom),
      ),
      KeyValueRow(
        label: 'Solde d’ouverture',
        value: account.openingBalance.text,
      ),
      if (account.lastReconciledOn case final day?)
        KeyValueRow(label: 'Rapproché le', value: dayText(day)),
      KeyValueRow(
        label: 'Lecture des CSV',
        value: account.csvProfile == null ? 'Non définie' : 'Définie',
      ),
      if (account.closed)
        const KeyValueRow(
          label: 'État',
          value: 'Clôturé',
          tone: PillTone.neutral,
        ),
    ],
  );
}

class const _Actions({
  required final BankAccount account,
  required final BankAccountDetailViewModel viewModel,
}) extends StatelessWidget {
  Future<void> _edit(BuildContext context, AccountFormMode mode) async {
    await Navigator.pushNamed<Object?>(
      context,
      BankingRoutes.accountForm,
      arguments: AccountFormArgs(mode, account: account),
    );
    await viewModel.load();
  }

  Future<void> _close(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Clôturer ce compte ?',
      message:
          'Le compte ne recevra plus de relevés. Ses relevés et pointages '
          'restent consultables.',
      confirmLabel: 'Clôturer le compte',
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.close(reauthRunnerOf(context));
    if (context.mounted) announce(context, result, 'Compte clôturé.');
  }

  @override
  Widget build(BuildContext context) => ActionRow(
    alignment: WrapAlignment.start,
    children: [
      AppButton(
        label: 'Modifier',
        style: AppButtonStyle.ghost,
        onPressed: () => _edit(context, AccountFormMode.edit),
      ),
      AppButton(
        label: 'Remplacer',
        style: AppButtonStyle.ghost,
        onPressed: () => _edit(context, AccountFormMode.replace),
      ),
      AppButton(
        label: 'Clôturer',
        style: AppButtonStyle.ghost,
        loading: viewModel.busy,
        onPressed: () => _close(context),
      ),
    ],
  );
}

class const _StatementRow({required final BankStatement statement})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RegisterRow(
    title:
        'Du ${dayText(statement.periodFrom)} au ${dayText(statement.periodTo)}',
    subtitle:
        '${statement.sourceLabel} · ${statement.linesImported} '
        'ligne${statement.linesImported > 1 ? 's' : ''} importée'
        '${statement.linesImported > 1 ? 's' : ''}',
    status: statement.isVoid
        ? const StatusPill(label: 'Annulé', tone: PillTone.neutral)
        : null,
    onTap: () => Navigator.pushNamed<Object?>(
      context,
      BankingRoutes.statement,
      arguments: ResourceArgs(statement.id),
    ),
  );
}

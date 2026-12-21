import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../models/bank_statement.dart';
import '../viewmodels/statements_viewmodels.dart';
import '../widgets/banking_common.dart';
import '../widgets/reason_sheet.dart';

class const StatementScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StatementViewModel>();
    final canWrite = canWriteDomain(context, MoneyDomain.banking);
    return SubPageScaffold(
      title: 'Relevé',
      fallbackRoute: MoneyRoutes.bankAccounts,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<BankStatement>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, statement) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (statement.isVoid)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: InlineMessage(
                    message:
                        'Import annulé${statement.voidReason == null ? '' : ' : ${statement.voidReason}'}.',
                    tone: PillTone.warning,
                  ),
                ),
              _Facts(statement: statement),
              const SizedBox(height: AppSpacing.md),
              ActionRow(
                alignment: WrapAlignment.start,
                children: [
                  AppButton(
                    label: 'Voir les lignes',
                    style: AppButtonStyle.ghost,
                    onPressed: () => Navigator.pushNamed<Object?>(
                      context,
                      MoneyRoutes.bankLines,
                      arguments: ResourceArgs(statement.id),
                    ),
                  ),
                  if (statement.hasFile)
                    AppButton(
                      label: 'Fichier d’origine',
                      style: AppButtonStyle.ghost,
                      onPressed: () => showDocumentViewer(
                        context,
                        title: 'Relevé ${statement.sourceLabel}',
                        fileName: 'releve-${statement.id}',
                        load: () => context.read<ApiClient>().fetchFile(
                          viewModel.filePath,
                          allowedContentTypes: null,
                        ),
                      ),
                    ),
                  if (canWrite && !statement.isVoid)
                    AppButton(
                      label: 'Annuler l’import',
                      style: AppButtonStyle.ghost,
                      loading: viewModel.busy,
                      onPressed: () => _void(context, viewModel),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _void(BuildContext context, StatementViewModel viewModel) async {
    final reason = await askReason(
      context,
      title: 'Annuler cet import ?',
      hint: 'Les lignes importées ne seront plus proposées au pointage.',
      confirmLabel: 'Annuler l’import',
    );
    if (reason == null || !context.mounted) return;
    final result = await viewModel.voidStatement(reason);
    if (context.mounted) announce(context, result, 'Import annulé.');
  }
}

class const _Facts({required final BankStatement statement})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RuledFacts(
    children: [
      KeyValueRow(
        label: 'Période',
        value:
            'Du ${dayText(statement.periodFrom)} au ${dayText(statement.periodTo)}',
      ),
      KeyValueRow(label: 'Format', value: statement.sourceLabel),
      if (statement.reference case final reference?)
        KeyValueRow(label: 'Référence', value: reference),
      if (statement.openingBalance case final balance?)
        KeyValueRow(label: 'Solde d’ouverture', value: balance.text),
      if (statement.closingBalance case final balance?)
        KeyValueRow(label: 'Solde de clôture', value: balance.text),
      KeyValueRow(
        label: 'Lignes dans le fichier',
        value: '${statement.linesTotal}',
      ),
      KeyValueRow(
        label: 'Lignes importées',
        value: '${statement.linesImported}',
      ),
      KeyValueRow(
        label: 'Doublons ignorés',
        value: '${statement.linesDuplicated}',
      ),
      KeyValueRow(
        label: 'Lignes refusées',
        value: '${statement.linesRejected}',
      ),
      if (statement.isCopy)
        const KeyValueRow(
          label: 'Nature',
          value: 'Copie d’un relevé déjà reçu',
        ),
      if (statement.createdAt case final at?)
        KeyValueRow(label: 'Importé le', value: dayText(at.toLocal())),
    ],
  );
}

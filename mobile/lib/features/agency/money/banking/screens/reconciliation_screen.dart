import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../models/bank_enums.dart';
import '../models/bank_reconciliation.dart';
import '../viewmodels/reconciliations_viewmodels.dart';
import '../widgets/banking_common.dart';

class const ReconciliationScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReconciliationViewModel>();
    final canWrite = canWriteDomain(context, MoneyDomain.banking);
    final item = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: item == null ? 'Rapprochement' : 'Arrêté au ${dayText(item.asOf)}',
      fallbackRoute: MoneyRoutes.reconciliations,
      footer: item != null && canWrite && item.isDraft
          ? AppButton(
              label: 'Valider le rapprochement',
              expanded: true,
              loading: viewModel.busy,
              onPressed: item.validatable
                  ? () async {
                      final result = await viewModel.validate();
                      if (context.mounted) {
                        announce(context, result, 'Rapprochement validé.');
                      }
                    }
                  : null,
            )
          : null,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<BankReconciliation>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, item) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              Row(
                children: [
                  StatusPill(
                    label: item.status.label,
                    tone: switch (item.status) {
                      ReconciliationStatus.validated => PillTone.success,
                      ReconciliationStatus.draft => PillTone.warning,
                      ReconciliationStatus.superseded => PillTone.neutral,
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (item.hasGap)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.md),
                  child: InlineMessage(
                    message:
                        'Le relevé présente un trou : le solde d’ouverture '
                        'ne correspond pas à la clôture précédente.',
                    tone: PillTone.warning,
                  ),
                ),
              if (item.isDraft && !item.validatable)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.md),
                  child: InlineMessage(
                    message:
                        'Un écart reste non expliqué : pointez ou ignorez les '
                        'mouvements restants avant de valider.',
                  ),
                ),
              _Figures(item: item),
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel(title: 'Reste à traiter'),
              RuledFacts(
                children: [
                  KeyValueRow(
                    label: 'Mouvements non pointés',
                    value: '${item.unmatchedLines.length}',
                  ),
                  KeyValueRow(
                    label: 'Écritures non pointées',
                    value: '${item.unmatchedEntries.length}',
                  ),
                  KeyValueRow(
                    label: 'Mouvements ignorés',
                    value: '${item.ignoredLines.length}',
                  ),
                ],
              ),
              if (item.truncated)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.sm),
                  child: InlineMessage(
                    message:
                        'Le détail est tronqué : les totaux restent exacts.',
                  ),
                ),
              if (item.hasBalanceProof) ...[
                const SizedBox(height: AppSpacing.md),
                ActionRow(
                  alignment: WrapAlignment.start,
                  children: [
                    AppButton(
                      label: 'Voir la preuve de solde',
                      style: AppButtonStyle.ghost,
                      onPressed: () => showDocumentViewer(
                        context,
                        title: 'Preuve de solde',
                        fileName: 'preuve-${item.id}',
                        load: () => context.read<ApiClient>().fetchFile(
                          viewModel.proofPath,
                          allowedContentTypes: ApiClient.attachmentContentTypes,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class const _Figures({required final BankReconciliation item})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RuledFacts(
    children: [
      KeyValueRow(label: 'Solde bancaire', value: item.bankBalance.text),
      KeyValueRow(label: 'Origine du solde', value: item.sourceLabel),
      KeyValueRow(label: 'Solde comptable', value: item.bookBalance.text),
      KeyValueRow(
        label: 'Mouvements non pointés',
        value: item.unmatchedLinesTotal.text,
      ),
      KeyValueRow(
        label: 'Écritures non pointées',
        value: item.unmatchedEntriesTotal.text,
      ),
      KeyValueRow(label: 'Mouvements ignorés', value: item.ignoredTotal.text),
      KeyValueRow(label: 'Décalage de date', value: item.timingDifference.text),
      KeyValueRow(
        label: 'Écart non expliqué',
        value: item.unexplainedDifference.text,
        emphasized: true,
        tone: item.unexplainedDifference.isZero
            ? PillTone.success
            : PillTone.danger,
      ),
      if (item.validatedAt case final at?)
        KeyValueRow(label: 'Validé le', value: dayText(at.toLocal())),
    ],
  );
}

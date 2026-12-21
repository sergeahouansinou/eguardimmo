import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../accounting_route_names.dart';
import '../models/accounting_labels.dart';
import '../models/journal_entry.dart';
import '../viewmodels/entry_viewmodel.dart';

class const EntryDetailScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<EntryViewModel>();
    return SubPageScaffold(
      title: 'Écriture',
      fallbackRoute: MoneyRoutes.entries,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<JournalEntry>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, entry) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              _Header(entry: entry),
              const SizedBox(height: AppSpacing.section),
              const SectionLabel(title: 'Lignes de l’écriture'),
              RuledGroup(
                children: [
                  for (final line in entry.lines)
                    RegisterRow(
                      title: line.account.title,
                      amount: line.amount.text,
                      subtitle: AccountingLabels.accountRole(line.account.role),
                      status: StatusPill(
                        label: line.isDebit ? 'Débit' : 'Crédit',
                        tone: PillTone.info,
                      ),
                      onTap: () => Navigator.pushNamed<Object?>(
                        context,
                        MoneyRoutes.ledger,
                        arguments: LedgerArgs(
                          account: line.account.id,
                          currency: line.amount.currency,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Header({required final JournalEntry entry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final reversal = entry.reversalOfId;
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(label: 'Libellé', value: entry.label),
          KeyValueRow(label: 'Pièce', value: entry.reference),
          KeyValueRow(
            label: 'Date',
            value: Formatters.dateLong(entry.entryDate),
          ),
          KeyValueRow(
            label: 'Journal',
            value: AccountingLabels.journal(entry.journal),
          ),
          KeyValueRow(
            label: 'Origine',
            value: AccountingLabels.source(entry.sourceType),
          ),
          KeyValueRow(
            label: 'Comptabilisée le',
            value: Formatters.dateLong(entry.postedAt),
          ),
          if (reversal != null)
            InkWell(
              onTap: () => Navigator.pushNamed<Object?>(
                context,
                AccountingRoutes.entry,
                arguments: ResourceArgs(reversal),
              ),
              child: const KeyValueRow(
                label: 'Contre-passation',
                value: 'Voir l’écriture d’origine',
                tone: PillTone.info,
              ),
            ),
        ],
      ),
    );
  }
}

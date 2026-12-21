import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/debt_row.dart';
import '../models/recovery_case.dart';
import '../models/recovery_enums.dart';
import '../viewmodels/recovery_viewmodels.dart';
import '../widgets/debt_widgets.dart';
import '../widgets/reminder_results_sheet.dart';

/// Point d'entrée du recouvrement : créances à relancer, dossiers ouverts,
/// balance âgée.
class const RecoveryHomeScreen({super.key}) extends StatefulWidget {
  @override
  State<RecoveryHomeScreen> createState() => _RecoveryHomeScreenState();
}

class _RecoveryHomeScreenState()
    extends State<RecoveryHomeScreen>
    with WriteReporting<RecoveryHomeScreen> {
  int _tab = 0;

  Future<void> _remindAll(
    DebtBookViewModel viewModel,
    List<DebtRow> rows,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Relancer ${rows.length} locataire${rows.length > 1 ? 's' : ''} ?',
      message:
          'Chaque locataire ayant un compte reçoit une notification de rappel. '
          'Un locataire déjà relancé aujourd’hui n’est pas relancé deux fois.',
      confirmLabel: 'Envoyer les relances',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    final done = await report(
      () => viewModel.remindAll(rows),
      'Relances traitées.',
    );
    if (done && mounted) {
      await showReminderResults(context, viewModel.lastResults, rows);
    }
  }

  @override
  Widget build(BuildContext context) {
    final debts = context.watch<DebtBookViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final book = debts.state.dataOrNull;
    final remindable = [
      for (final row in book?.rows ?? const <DebtRow>[])
        if (row.hasAccount && row.recoveryCase == null) row,
    ];
    return SubPageScaffold(
      title: 'Recouvrement',
      fallbackRoute: RouteName.agencyHome,
      action: PopupMenuButton<String>(
        tooltip: 'Autres écrans',
        onSelected: (route) => Navigator.pushNamed<Object?>(context, route),
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: RouteName.agencyAgedBalance,
            child: Text('Balance âgée'),
          ),
          PopupMenuItem(
            value: RouteName.agencyTenantsHome,
            child: Text('Locataires'),
          ),
        ],
      ),
      bottom: UnderlineTabs(
        labels: const ['Créances', 'Dossiers'],
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      footer:
          _tab == 0 &&
              debts.tab == DebtTab.current &&
              remindable.isNotEmpty &&
              (access?.recoveryWrite ?? false)
          ? AppButton(
              label:
                  'Relancer ${remindable.length} locataire${remindable.length > 1 ? 's' : ''}',
              expanded: true,
              loading: debts.busy,
              onPressed: () => _remindAll(debts, remindable.take(100).toList()),
            )
          : null,
      body: Column(
        children: [
          if (writeError case final message?)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.md,
                AppSpacing.screenGutter,
                0,
              ),
              child: InlineMessage(message: message),
            ),
          Expanded(child: _tab == 0 ? const _Debts() : const _Cases()),
        ],
      ),
    );
  }
}

class const _Debts() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DebtBookViewModel>();
    final book = viewModel.state.dataOrNull;
    void open(DebtRow row) => Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyTenant,
      arguments: ResourceArgs(row.partyId, tab: 2),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            AppSpacing.md,
            AppSpacing.screenGutter,
            0,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final tab in DebtTab.values)
                  AppChoiceChip(
                    label: book == null
                        ? tab.label
                        : '${tab.label} (${book.tabs[tab] ?? 0})',
                    selected: tab == viewModel.tab,
                    onSelected: () => viewModel.select(tab),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: DisplayListView<DebtRow>(
            controller: context.read<ListDisplayController<DebtRow>>(),
            state: viewModel.state.map((book) => book.rows),
            onRefresh: viewModel.load,
            emptyMessage: switch (viewModel.tab) {
              DebtTab.current => 'Aucune créance à relancer : tout est à jour.',
              DebtTab.plan => 'Aucune dette en plan d’apurement.',
              DebtTab.procedure => 'Aucune dette en procédure.',
              DebtTab.settled => 'Aucune dette soldée récemment.',
            },
            header: [if (book != null) _Summary(book: book)],
            itemBuilder: (context, row, mode) => switch (mode) {
              DisplayMode.compact => CompactRow(
                title: row.partyName,
                subtitle: [
                  if (row.daysOverdue != null) daysLate(row.daysOverdue!),
                  row.leaseReference,
                ].join(' · '),
                trailing: row.outstanding.text,
                onTap: () => open(row),
              ),
              _ => DebtCard(debt: row, onTap: () => open(row)),
            },
          ),
        ),
      ],
    );
  }
}

class const _Summary({required final DebtBook book}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = book.summary;
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(
            label: 'Dettes · locataires',
            value: '${summary.debts} · ${summary.tenants}',
          ),
          KeyValueRow(
            label: 'Total dû',
            value: summary.total.text,
            emphasized: true,
          ),
          AgeBucketRows(buckets: summary.buckets),
        ],
      ),
    );
  }
}

class const _Cases() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CasesViewModel>();
    void open(RecoveryCase item) => Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyRecoveryCase,
      arguments: ResourceArgs(item.id),
    );
    return DisplayListView<RecoveryCase>(
      controller: context.read<ListDisplayController<RecoveryCase>>(),
      state: viewModel.state,
      onRefresh: viewModel.load,
      emptyMessage:
          'Aucun dossier de recouvrement. Ouvrez-en un depuis une créance.',
      itemBuilder: (context, item, mode) => switch (mode) {
        DisplayMode.compact => CompactRow(
          title: item.debtorName ?? 'Débiteur non renseigné',
          subtitle: '${item.number} · ${item.status.label}',
          trailing: item.outstanding.text,
          onTap: () => open(item),
        ),
        _ => RegisterRow(
          title: item.debtorName ?? 'Débiteur non renseigné',
          amount: item.outstanding.text,
          subtitle: [
            item.number,
            ?item.leaseReference,
            '${item.itemsCount} créance${item.itemsCount > 1 ? 's' : ''}',
          ].join(' · '),
          status: StatusPill(
            label: item.status.label,
            tone: caseTone(item.status),
          ),
          note: 'Ouvert le ${Formatters.dateLong(item.openedOn)}',
          onTap: () => open(item),
        ),
      },
    );
  }
}

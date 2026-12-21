import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/underline_tabs.dart';
import '../models/payout_batch.dart';
import '../models/payouts_overview.dart';
import '../models/rows.dart';
import '../ownerfunds_route_names.dart';
import '../viewmodels/lists_viewmodels.dart';
import '../viewmodels/payouts_viewmodel.dart';
import '../widgets/owner_funds_parts.dart';
import '../widgets/payout_tiles.dart';

class const PayoutsScreen({super.key}) extends StatefulWidget {
  @override
  State<PayoutsScreen> createState() => _PayoutsScreenState();
}

class _PayoutsScreenState()
    extends State<PayoutsScreen>
    with OwnerFundsWrites<PayoutsScreen> {
  int _tab = 0;

  Future<void> _open(String route, String id) async {
    await Navigator.pushNamed<Object?>(
      context,
      route,
      arguments: ResourceArgs(id),
    );
    if (!mounted) return;
    await Future.wait([
      context.read<PayoutsViewModel>().load(),
      context.read<BatchesViewModel>().load(),
      context.read<PayoutHistoryViewModel>().load(),
    ]);
  }

  Future<void> _prepare() async {
    final model = context.read<PayoutsViewModel>();
    final picked = model.picked;
    if (picked.isEmpty) return;
    final names = model.state.dataOrNull?.names;
    final confirmed = await confirmAction(
      context,
      title:
          'Préparer un lot de ${picked.length} '
          'mandant${picked.length > 1 ? 's' : ''} ?',
      message:
          '${[for (final a in picked.take(3)) '${names?.of(a.mandantId) ?? 'Mandant'} (${a.net.text})'].join(', ')}'
          '${picked.length > 3 ? ' et ${picked.length - 3} autre${picked.length > 4 ? 's' : ''}' : ''}. '
          'Un brouillon est créé : rien n’est ordonné à la banque avant sa validation.',
      confirmLabel: 'Préparer le lot',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    final done = await report(model.createBatch, 'Lot préparé.');
    final batch = model.created;
    if (done && batch != null && mounted) {
      await _open(OwnerFundsRoutes.batch, batch.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = ownerFundsAccessOf(context);
    final payouts = context.watch<PayoutsViewModel>();
    final count = payouts.picked.length;
    return SubPageScaffold(
      title: 'Reversements',
      fallbackRoute: RouteName.agencyMoneyHome,
      bottom: UnderlineTabs(
        labels: const ['À reverser', 'Lots', 'Reversés'],
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      footer: _tab == 0 && access.canPrepare && count > 0
          ? AppButton(
              label: 'Préparer le lot ($count)',
              expanded: true,
              loading: payouts.busy,
              onPressed: _prepare,
            )
          : null,
      body: switch (_tab) {
        0 => _ToPayTab(error: writeErrorBanner, onOpen: _open),
        1 => _BatchesTab(onOpen: _open),
        _ => _HistoryTab(onOpen: _open),
      },
    );
  }
}

typedef _Open = Future<void> Function(String route, String id);

class const _ToPayTab({
  required final Widget? error,
  required final _Open onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<PayoutsViewModel>();
    final access = ownerFundsAccessOf(context);
    final data = model.state.dataOrNull;
    final names = data?.names;
    final state = model.state.map(
      (d) => [
        for (final account in d.preview.accounts)
          PayoutLine(account, d.names.of(account.mandantId)),
      ],
    );
    final selected = model.selected;
    return DisplayListView<PayoutLine>(
      controller: context.read<ListDisplayController<PayoutLine>>(),
      state: state,
      onRefresh: model.load,
      emptyMessage: 'Aucun mandant n’a de solde à reverser pour le moment.',
      header: [
        ?error,
        if (data != null) ...[
          NamesNotice(notice: names?.notice),
          SecondaryReadNotice(data.overview.error, 'Le détail du mois'),
          if (data.preview.truncated)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InlineMessage(
                message:
                    'Aperçu limité aux ${data.preview.limit} comptes les plus élevés.',
                tone: PillTone.info,
              ),
            ),
          if (data.overview.value case final overview?)
            _Kpis(overview: overview, selectedCount: selected.length),
        ],
      ],
      itemBuilder: (context, line, mode) => PayoutLineTile(
        line: line,
        mode: mode,
        selected: selected.contains(line.account.mandantId),
        canSelect: access.canPrepare,
        onSelected: (_) => model.toggle(line.account.mandantId),
        onOpen: () => onOpen(OwnerFundsRoutes.mandant, line.account.mandantId),
      ),
    );
  }
}

class const _Kpis({
  required final PayoutsOverview overview,
  required final int selectedCount,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lastRun = overview.lastRun;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InfoCard(
        child: Column(
          children: [
            KeyValueRow(
              label: 'À reverser ce mois',
              value: overview.toPay.text,
              emphasized: true,
            ),
            KeyValueRow(
              label: 'Mandants sélectionnés',
              value: '$selectedCount',
            ),
            if (overview.scheduledOn != null)
              KeyValueRow(
                label: 'Virements prévus le',
                value: dayText(overview.scheduledOn),
              ),
            KeyValueRow(
              label: 'Dernier lot exécuté',
              value: lastRun == null
                  ? 'Aucun'
                  : '${dayText(lastRun.executedOn)} · ${lastRun.total.text}',
            ),
            if (overview.unpaid.installments > 0)
              KeyValueRow(
                label: 'Loyers impayés hors lot',
                value:
                    '${overview.unpaid.installments} · ${overview.unpaid.amount.text}',
                tone: PillTone.warning,
              ),
          ],
        ),
      ),
    );
  }
}

class const _BatchesTab({required final _Open onOpen}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<BatchesViewModel>();
    return DisplayListView<PayoutBatch>(
      controller: context.read<ListDisplayController<PayoutBatch>>(),
      state: model.state,
      onRefresh: model.load,
      emptyMessage: 'Aucun lot de reversements : préparez-en un depuis l’onglet « À reverser ».',
      itemBuilder: (context, batch, mode) => BatchTile(
        batch: batch,
        mode: mode,
        onOpen: () => onOpen(OwnerFundsRoutes.batch, batch.id),
      ),
    );
  }
}

class const _HistoryTab({required final _Open onOpen}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<PayoutHistoryViewModel>();
    return DisplayListView<PayoutHistoryEntry>(
      controller: context.read<ListDisplayController<PayoutHistoryEntry>>(),
      state: model.state,
      onRefresh: model.load,
      emptyMessage: 'Aucun reversement n’a encore été exécuté.',
      itemBuilder: (context, entry, mode) => HistoryTile(
        entry: entry,
        mode: mode,
        onOpen: () => onOpen(OwnerFundsRoutes.batch, entry.batchId),
      ),
    );
  }
}

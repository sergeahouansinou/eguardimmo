import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/money.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_section.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/status_pill.dart';
import '../../profiles/widgets/profile_home_scaffold.dart';
import '../home/models/home_blocks.dart';
import '../home/viewmodels/agency_home_viewmodels.dart';
import '../home/widgets/agency_home_blocks.dart';
import '../home/widgets/optional_section.dart';
import '../models/agency_dashboard.dart';
import '../models/unpaid_item.dart';
import '../viewmodels/agency_viewmodels.dart';
import '../widgets/agency_header.dart';
import '../widgets/agency_headline.dart';

class const AgencyHomeScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final kpis = context.watch<AgencyKpisViewModel>();
    final payouts = context.watch<AgencyPayoutsViewModel>();
    final alerts = context.watch<AgencyAlertsViewModel>();
    final unpaid = context.watch<UnpaidViewModel>();
    final park = context.watch<ParkHealthViewModel>();
    final counters = context.watch<LandlordCountersViewModel>();
    final spend = context.watch<MonthSpendViewModel>();
    final week = context.watch<WeekViewModel>();
    final live = context.watch<LiveViewModel>();
    final unread = context.watch<MessagingUnreadViewModel>();
    return ProfileHomeScaffold(
      header: const AgencyHeader(),
      onRefresh: () => Future.wait([
        kpis.load(),
        payouts.load(),
        alerts.load(),
        unpaid.load(),
        park.load(),
        counters.load(),
        spend.load(),
        week.load(),
        live.load(),
        unread.load(),
      ]),
      children: [
        const AgencyHeadline(),
        const HomeShortcuts(),
        AsyncSection<AgencyKpis>(
          title: 'Appelé et encaissé du mois (écritures)',
          state: kpis.state,
          onRetry: kpis.load,
          builder: (context, data) => _KpisBody(kpis: data),
        ),
        AsyncSection<List<UnpaidItem>>(
          title: 'Impayés',
          state: unpaid.state,
          onRetry: unpaid.load,
          emptyMessage: 'Aucun impayé : toutes les échéances sont à jour.',
          isEmpty: (items) => items.isEmpty,
          builder: (context, items) => _UnpaidBody(items: items),
        ),
        if (!isWithheld(park.state))
          OptionalSection<ParkHealth>(
            title: 'Santé du parc',
            state: park.state,
            onRetry: park.load,
            builder: (context, data) =>
                ParkHealthBody(park: data, counters: counters.state.dataOrNull),
          ),
        if (!isWithheld(week.state))
          OptionalSection<List<WeekEvent>>(
            title: 'Cette semaine',
            state: week.state,
            onRetry: week.load,
            emptyMessage: 'Rien de prévu dans les sept prochains jours.',
            isEmpty: (events) => events.isEmpty,
            builder: (context, events) => WeekBody(events: events),
          ),
        if (!isWithheld(spend.state))
          OptionalSection<MonthSpend>(
            title: 'Dépenses du mois',
            state: spend.state,
            onRetry: spend.load,
            builder: (context, data) => SpendBody(spend: data),
          ),
        AsyncSection<AgencyPayouts>(
          title: 'Reversements aux propriétaires',
          state: payouts.state,
          onRetry: payouts.load,
          builder: (context, data) => _PayoutsBody(payouts: data),
        ),
        AsyncSection<AgencyAlerts>(
          title: 'À surveiller',
          state: alerts.state,
          onRetry: alerts.load,
          builder: (context, data) => _AlertsBody(alerts: data),
        ),
        if (!isWithheld(live.state))
          OptionalSection<List<LiveEntry>>(
            title: 'En direct',
            state: live.state,
            onRetry: live.load,
            emptyMessage: 'Aucune activité récente.',
            isEmpty: (entries) => entries.isEmpty,
            builder: (context, entries) => LiveBody(entries: entries),
          ),
      ],
    );
  }
}

class const _KpisBody({required final AgencyKpis kpis})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatTilePair(
          left: StatTile(
            label: 'Encaissé',
            value: kpis.rentCollected.text,
            detail: kpis.collectionRateText == null
                ? 'Aucun loyer appelé'
                : '${kpis.collectionRateText} de l’appelé',
          ),
          right: StatTile(
            label: 'Appelé',
            value: kpis.rentCalled.text,
            detail: kpis.periodClosed ? 'Période clôturée' : 'Période ouverte',
            detailTone: kpis.periodClosed ? PillTone.success : PillTone.info,
          ),
        ),
        KeyValueRow(
          label: 'Période',
          value: Formatters.monthYear(kpis.monthStart),
        ),
        KeyValueRow(label: 'Honoraires nets', value: kpis.feesNet.text),
      ],
    );
  }
}

class const _UnpaidBody({required final List<UnpaidItem> items})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final totals = <String, int>{};
    for (final item in items) {
      totals.update(
        item.outstanding.currency,
        (sum) => sum + item.outstanding.minor,
        ifAbsent: () => item.outstanding.minor,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatTilePair(
          left: StatTile(
            label: 'Reste dû',
            value: [
              for (final MapEntry(:key, :value) in totals.entries)
                Money(value, key).text,
            ].join(' + '),
            detail: 'en retard',
            detailTone: PillTone.danger,
          ),
          right: StatTile(
            label: 'Créances',
            value: '${items.length}',
            detail: AgencyHeadline.lateTenants(
              AgencyHeadline.tenantsLate(items),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () =>
                RouterManager.go(Navigator.of(context), RouteName.agencyUnpaid),
            child: const Text('Voir les impayés'),
          ),
        ),
      ],
    );
  }
}

class const _PayoutsBody({required final AgencyPayouts payouts})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatTilePair(
          left: StatTile(
            label: 'À reverser',
            value: payouts.payableTotal.text,
            detail: payouts.mandantsWithPayable > 1
                ? '${payouts.mandantsWithPayable} propriétaires'
                : '${payouts.mandantsWithPayable} propriétaire',
          ),
          right: StatTile(
            label: 'En transit',
            value: payouts.inTransitTotal.text,
            detail: payouts.pendingItems > 1
                ? '${payouts.pendingItems} reversements en attente'
                : '${payouts.pendingItems} reversement en attente',
          ),
        ),
        if (payouts.activeHolds > 0)
          KeyValueRow(
            label: 'Retenues actives',
            value: '${payouts.activeHolds}',
          ),
        if (payouts.topMandants.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Plus gros montants à reverser',
            style: theme.textTheme.titleSmall,
          ),
          for (final mandant in payouts.topMandants)
            KeyValueRow(
              label: mandant.name ?? 'Propriétaire sans nom',
              value: mandant.payable.text,
            ),
        ],
      ],
    );
  }
}

class const _AlertsBody({required final AgencyAlerts alerts})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: context.palette.textMuted,
    );
    final nothing =
        alerts.mandatesToRenewCount == 0 &&
        alerts.certificatesToRenew == 0 &&
        alerts.reportsDue == 0;
    if (nothing) {
      return Text('Rien à signaler pour le moment.', style: muted);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (alerts.mandatesToRenewCount > 0) ...[
          KeyValueRow(
            label: 'Mandats à renouveler',
            value: '${alerts.mandatesToRenewCount}',
            emphasized: true,
          ),
          for (final mandate in alerts.mandatesToRenew)
            Text(
              '${mandate.reference} · échéance le ${Formatters.dateLong(mandate.endsOn)}',
              style: muted,
            ),
        ],
        if (alerts.certificatesToRenew > 0)
          KeyValueRow(
            label: 'Certificats à renouveler',
            value: '${alerts.certificatesToRenew}',
          ),
        if (alerts.reportsDue > 0)
          KeyValueRow(
            label: 'Comptes rendus à publier',
            value:
                '${alerts.reportsDue} (${Formatters.dateRange(alerts.reportsPeriodStart, alerts.reportsPeriodEnd)})',
          ),
      ],
    );
  }
}

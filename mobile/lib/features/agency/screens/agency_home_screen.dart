import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/money.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/services/app_clock.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../home/models/home_blocks.dart';
import '../home/viewmodels/agency_home_viewmodels.dart';
import '../home/widgets/dash_headline.dart';
import '../home/widgets/dash_parts.dart';
import '../home/widgets/dash_tiles.dart';
import '../home/widgets/follow_up.dart';
import '../home/widgets/live_feed.dart';
import '../home/widgets/optional_section.dart';
import '../home/widgets/park_ribbon.dart';
import '../home/widgets/week_bars.dart';
import '../models/agency_dashboard.dart';
import '../models/unpaid_item.dart';
import '../money/money_route_names.dart';
import '../ui/ag_headers.dart';
import '../ui/ag_pages.dart';
import '../ui/ag_style.dart';
import '../viewmodels/agency_viewmodels.dart';
import '../widgets/agency_headline.dart';

class const AgencyHomeScreen({super.key}) extends StatelessWidget {
  static String _sum(List<UnpaidItem> items) {
    final totals = <String, int>{};
    for (final item in items) {
      totals.update(
        item.outstanding.currency,
        (sum) => sum + item.outstanding.minor,
        ifAbsent: () => item.outstanding.minor,
      );
    }
    return [
      for (final MapEntry(:key, :value) in totals.entries)
        Money(value, key).text,
    ].join(' + ');
  }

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
    final navigator = Navigator.of(context);
    void go(String route) => RouterManager.go(navigator, route);
    final name = context.watch<SessionViewModel>().user?.name.trim() ?? '';
    final first = name.isEmpty ? null : name.split(RegExp(r'\s+')).first;
    final unpaidItems = unpaid.state.dataOrNull;
    final kpiData = kpis.state.dataOrNull;
    final parkData = park.state.dataOrNull;
    final spendData = spend.state.dataOrNull;
    final rate = kpiData?.collectionRateBasisPoints;
    final now = context.read<AppClock>().now();
    Future<void> refresh() async {
      await Future.wait([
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
      ]);
    }

    final lateCount = unpaidItems == null
        ? null
        : AgencyHeadline.tenantsLate(unpaidItems);
    final tiles = [
      DashTileData(
        label: 'Encaissé',
        value: kpiData?.rentCollected.text ?? '—',
        detail: rate == null
            ? 'ce mois'
            : '${kpiData!.collectionRateText} du dû',
        detailColor: AgColors.successDark,
        onTap: () => go(MoneyRoutes.payments),
      ),
      DashTileData(
        label: 'En retard',
        value: unpaidItems == null ? '—' : _sum(unpaidItems),
        valueColor: AgColors.error,
        detail: lateCount == null
            ? 'impayés'
            : '$lateCount locataire${lateCount > 1 ? 's' : ''}',
        onTap: () => go(RouteName.agencyUnpaid),
      ),
      DashTileData(
        label: 'Occupation',
        value: parkData?.occupationText ?? '—',
        detail: parkData == null
            ? 'parc'
            : '${parkData.rented} bien${parkData.rented > 1 ? 's' : ''} loué${parkData.rented > 1 ? 's' : ''}',
        ring: parkData == null || parkData.units == 0
            ? null
            : (parkData.units - parkData.vacant) / parkData.units,
        onTap: () => go(RouteName.agencyPortfolio),
      ),
      DashTileData(
        label: 'Dépenses',
        value: spendData?.expenses.text ?? '—',
        valueColor: AgColors.text,
        detail: spendData == null
            ? 'ce mois'
            : 'Résultat ${spendData.net.text}',
        detailColor: spendData != null && spendData.net.minor < 0
            ? AgColors.error
            : AgColors.muted,
        onTap: () => go(MoneyRoutes.expenses),
      ),
    ];
    final sections = <Widget>[
      DashHeadline(
        firstName: first,
        late: lateCount,
        renew: counters.state.dataOrNull?.leasesEnding,
      ),
      if (!isWithheld(park.state)) ...[
        DashTitle(
          'Santé du parc',
          link: parkData == null ? null : '${parkData.units} biens',
          onLink: () => go(RouteName.agencyPortfolio),
        ),
        DashAsync<ParkHealth?>(
          state: park.state,
          onRetry: park.load,
          builder: (data) => data == null || data.cells.isEmpty
              ? Text('Aucun bien dans le parc.', style: AgText.small)
              : ParkRibbon(cells: data.cells),
        ),
      ],
      const SizedBox(height: 4),
      DashTiles(tiles: tiles),
      if (!isWithheld(live.state)) ...[
        DashTitle(
          'En direct',
          link: 'Journal ›',
          onLink: () => go(RouteName.agencyActivity),
        ),
        DashAsync<List<LiveEntry>?>(
          state: live.state,
          onRetry: live.load,
          builder: (entries) => entries == null || entries.isEmpty
              ? Text('Aucune activité récente.', style: AgText.small)
              : LiveFeed(entries: entries, now: now),
        ),
      ],
      if (!isWithheld(week.state)) ...[
        DashTitle(
          'Cette semaine',
          link: 'Planning ›',
          onLink: () => go(RouteName.agencyPlanningHome),
        ),
        DashAsync<List<WeekEvent>?>(
          state: week.state,
          onRetry: week.load,
          builder: (events) => WeekBars(events: events ?? const [], now: now),
        ),
      ],
      Wrap(
        spacing: 20,
        children: [
          _FooterLink('Quittances', () => go(MoneyRoutes.receipts)),
          _FooterLink('Baux', () => go(RouteName.agencyLeasesHome)),
          _FooterLink('Recouvrements', () => go(RouteName.agencyRecoveryHome)),
        ],
      ),
      if (parkData != null) ...[
        const DashTitle('Suivi du parc'),
        ParkFollowUp(park: parkData, counters: counters.state.dataOrNull),
      ],
      const DashTitle('Reversements aux propriétaires'),
      DashAsync<AgencyPayouts>(
        state: payouts.state,
        onRetry: payouts.load,
        builder: (data) => PayoutsFollowUp(payouts: data),
      ),
      const DashTitle('À surveiller'),
      DashAsync<AgencyAlerts>(
        state: alerts.state,
        onRetry: alerts.load,
        builder: (data) => AlertsFollowUp(alerts: data),
      ),
      const DashTitle('Raccourcis'),
      const ShortcutRows(),
    ];
    return Scaffold(
      backgroundColor: AgColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AgRootHeader(ring: rate == null ? .63 : rate / 10000),
            Expanded(
              child: RefreshIndicator(
                onRefresh: refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    16 + AgRootPage.tabsReserve,
                  ),
                  children: sections,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _FooterLink(final String label, final VoidCallback onTap)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Center(widthFactor: 1, child: Text(label, style: AgText.link)),
      ),
    ),
  );
}

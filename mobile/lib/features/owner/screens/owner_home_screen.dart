import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/money.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/owner_dashboard.dart';
import '../models/owner_home.dart';
import '../viewmodels/owner_access_viewmodel.dart';
import '../viewmodels/owner_home_viewmodel.dart';
import '../widgets/agency_picker.dart';
import '../widgets/home_activities.dart';
import '../widgets/home_alerts.dart';
import '../widgets/home_chart.dart';
import '../widgets/home_link.dart';
import '../widgets/home_mandate.dart';
import '../widgets/home_payout_card.dart';
import '../widgets/home_summary.dart';
import '../widgets/owner_icons.dart';
import '../widgets/owner_kpi_grid.dart';
import '../widgets/owner_text.dart';
import '../widgets/paper_section_head.dart';

/// Écran 198 : tableau de bord du propriétaire.
class const OwnerHomeScreen({super.key}) extends StatelessWidget {
  static void _go(BuildContext context, String route) =>
      RouterManager.go(Navigator.of(context), route);

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OwnerHomeViewModel>();
    return SpaceRoot(
      subtitle: 'Espace propriétaire',
      title: 'Tableau de bord',
      body: AsyncBody<OwnerDashboard>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, dashboard) => SpScroll(
          gap: 12,
          onRefresh: viewModel.load,
          children: _sections(context, dashboard),
        ),
      ),
    );
  }

  List<Widget> _sections(BuildContext context, OwnerDashboard dashboard) {
    final home = dashboard.home;
    final access = context.watch<OwnerAccessViewModel>().selected;
    final payouts = home.payouts;
    final payout = payouts?.pending;
    final mandate = dashboard.mandate;
    final alerts = _alerts(context, home);
    return [
      if (access != null && (access.inGrace || access.readOnly))
        OwnerAccessNote(access: access),
      PaperSectionHead(
        title: SpDates.monthYear(home.monthStart),
        trailing: HomeLink(
          label: 'Relevés',
          onTap: () => _go(context, RouteName.ownerStatement),
        ),
      ),
      HomeBigFigure(collected: home.collected, called: home.called),
      OwnerKpiGrid(
        items: [
          if (payouts != null)
            OwnerKpi(
              label: 'À verser',
              value: (payout?.net ?? Money(0, home.currency)).text,
              color: SpColors.okDark,
              onTap: () => _go(context, RouteName.ownerPayouts),
            ),
          OwnerKpi(label: 'Travaux imputés', value: dashboard.works.text),
          OwnerKpi(
            label: 'En retard',
            value: home.arrears.text,
            color: HomeColors.error,
            onTap: () => _go(context, RouteName.ownerProperties),
          ),
          OwnerKpi(label: 'Honoraires du mois', value: dashboard.fees.text),
        ],
      ),
      if (home.called.minor > 0)
        HomeCollectionRate(collected: home.collected, called: home.called),
      if (payout != null && !payout.net.isZero) ...[
        const PaperSectionHead(title: 'Prochain virement'),
        HomePayoutCard(
          net: payout.net,
          date: payouts?.nextDate,
          agencyName: home.agencyName,
          onTap: () => _go(context, RouteName.ownerPayouts),
        ),
        if (payouts?.nextNotice case final notice?)
          NoteLine(icon: SpIcons.calendar, text: payoutNoticeLabel(notice)),
      ],
      if (alerts.isNotEmpty) ...[
        const PaperSectionHead(title: 'Alertes'),
        for (final alert in alerts) HomeAlert(alert: alert),
      ],
      const PaperSectionHead(title: 'Activités'),
      HomeActivities(
        items: [
          HomeActivity(
            icon: OwnerIcons.report,
            label: 'Relevés',
            onTap: () => _go(context, RouteName.ownerStatement),
          ),
          HomeActivity(
            icon: OwnerIcons.payouts,
            label: 'Virements',
            onTap: () => _go(context, RouteName.ownerPayouts),
          ),
          HomeActivity(
            icon: OwnerIcons.tax,
            label: 'Fiscalité',
            onTap: () => _go(context, RouteName.ownerTax),
          ),
        ],
      ),
      const PaperSectionHead(title: 'Loyers encaissés par mois'),
      HomeBarChart(
        bars: [
          for (final month in dashboard.months)
            HomeBar(month: month.month, value: dashboard.collectedIn(month)),
        ],
      ),
      PaperSectionHead(
        title: 'Mes biens',
        ruled: false,
        trailing: HomeLink(
          label: 'Tout voir',
          onTap: () => _go(context, RouteName.ownerProperties),
        ),
      ),
      OwnerKpiGrid(
        items: [
          OwnerKpi(
            label: 'Total biens',
            value: '${home.units.length}',
            icon: OwnerIcons.properties,
            iconColor: SpColors.warnDark,
            onTap: () => _go(context, RouteName.ownerProperties),
          ),
          OwnerKpi(
            label: 'Loués',
            value: '${home.letCount}',
            color: SpColors.okDark,
            icon: OwnerIcons.let,
            iconColor: HomeColors.accent,
            onTap: () => _go(context, RouteName.ownerProperties),
          ),
          OwnerKpi(
            label: 'Vacants',
            value: '${home.vacantCount}',
            color: SpColors.warnDark,
            icon: OwnerIcons.vacant,
            iconColor: SpColors.warnDark,
            onTap: () => _go(context, RouteName.ownerProperties),
          ),
          OwnerKpi(
            label: 'En retard',
            value: '${home.lateCount}',
            color: HomeColors.error,
            icon: OwnerIcons.alertFill,
            iconColor: HomeColors.error,
            onTap: () => _go(context, RouteName.ownerProperties),
          ),
        ],
      ),
      if (mandate != null) ...[
        const PaperSectionHead(title: 'Mon mandat'),
        HomeMandateCard(mandate: mandate, onAgencyTap: agencyPickerOf(context)),
      ],
    ];
  }

  List<HomeAlertData> _alerts(BuildContext context, OwnerHome home) {
    final late = home.units.where((u) => u.state == UnitState.late).toList();
    final vacant = home.units
        .where((u) => u.state == UnitState.vacant)
        .toList();
    final report = home.lastReport;
    final days = plural(home.arrearsMaxDays, 'jour', 'jours');
    return [
      if (home.arrearsCount > 0)
        HomeAlertData(
          icon: OwnerIcons.alertFill,
          color: HomeColors.error,
          title:
              '${home.arrearsCount} ${plural(home.arrearsCount, 'loyer en retard', 'loyers en retard')} · ${home.arrears.text}',
          detail: late.length == 1
              ? '${late.first.label} · ${home.arrearsMaxDays} $days'
              : 'Jusqu’à ${home.arrearsMaxDays} $days de retard',
          badge: 'Impayé',
          onTap: () => late.length == 1
              ? Navigator.pushNamed<Object?>(
                  context,
                  RouteName.ownerProperty,
                  arguments: ResourceArgs(late.first.id),
                )
              : _go(context, RouteName.ownerProperties),
        ),
      if (report != null && !report.isRead)
        HomeAlertData(
          icon: OwnerIcons.report,
          color: HomeColors.accentDark,
          title:
              'Nouveau relevé : ${reportMonthLabel(report.periodStart, report.periodEnd)}',
          detail: [
            report.number,
            if (report.publishedAt case final published?)
              'publié le ${SpDates.full(published.toLocal())}',
          ].join(' · '),
          badge: 'Nouveau',
          onTap: () => Navigator.pushNamed<Object?>(
            context,
            RouteName.ownerStatementDetail,
            arguments: ResourceArgs(report.id),
          ),
        ),
      if (vacant.isNotEmpty)
        HomeAlertData(
          icon: OwnerIcons.alert,
          color: SpColors.warnDark,
          title:
              '${vacant.length} ${plural(vacant.length, 'bien vacant', 'biens vacants')}',
          detail: vacant.map((u) => u.label).join(', '),
          badge: 'À suivre',
          onTap: () => _go(context, RouteName.ownerProperties),
        ),
    ];
  }
}

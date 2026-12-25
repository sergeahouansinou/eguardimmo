import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/router_manager.dart';
import '../../../../core/utils/formatters.dart';
import '../../../notifications/viewmodels/unread_count_viewmodel.dart';
import '../../models/agency_dashboard.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../models/home_blocks.dart';
import '../viewmodels/agency_home_viewmodels.dart';

class const _Row({
  required final String label,
  required final String value,
  final VoidCallback? onTap,
  Color? valueColor,
}) extends StatelessWidget {
  final Color? _valueColor = valueColor;
  Color get valueColor => _valueColor ?? AgColors.text;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: '$label : $value',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              Expanded(child: Text(label, style: AgText.body)),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: AgText.row.copyWith(color: valueColor),
                ),
              ),
              if (onTap != null)
                Icon(AgIcons.chevron, size: 14, color: AgColors.muted),
            ],
          ),
        ),
      ),
    ),
  );
}

class const ParkFollowUp({
  super.key,
  required final ParkHealth park,
  final LandlordCounters? counters,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return AgRegistre(
      children: [
        _Row(label: 'Lots vacants', value: '${park.vacant}'),
        _Row(label: 'Sous mandat', value: '${park.underMandate}'),
        if (park.onNotice > 0)
          _Row(label: 'Congés donnés', value: '${park.onNotice}'),
        if (counters != null) ...[
          _Row(
            label: 'Baux se terminant sous 90 jours',
            value: '${counters!.leasesEnding}',
          ),
          _Row(
            label: 'Interventions ouvertes',
            value: '${counters!.openInterventions}',
          ),
        ],
        _Row(
          label: 'Voir le parc',
          value: '${park.units} lots',
          onTap: () => RouterManager.go(navigator, RouteName.agencyPortfolio),
        ),
      ],
    );
  }
}

class const PayoutsFollowUp({super.key, required final AgencyPayouts payouts})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AgRegistre(
    children: [
      _Row(
        label: 'À reverser',
        value:
            '${payouts.payableTotal.text} · ${payouts.mandantsWithPayable} propriétaire${payouts.mandantsWithPayable > 1 ? 's' : ''}',
      ),
      _Row(
        label: 'En transit',
        value:
            '${payouts.inTransitTotal.text} · ${payouts.pendingItems} en attente',
      ),
      if (payouts.activeHolds > 0)
        _Row(label: 'Retenues actives', value: '${payouts.activeHolds}'),
      for (final mandant in payouts.topMandants)
        _Row(
          label: mandant.name ?? 'Propriétaire sans nom',
          value: mandant.payable.text,
        ),
    ],
  );
}

class const AlertsFollowUp({super.key, required final AgencyAlerts alerts})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final nothing =
        alerts.mandatesToRenewCount == 0 &&
        alerts.certificatesToRenew == 0 &&
        alerts.reportsDue == 0;
    if (nothing) {
      return const AgRegistre(
        children: [_Row(label: 'Rien à signaler pour le moment.', value: '')],
      );
    }
    return AgRegistre(
      children: [
        if (alerts.mandatesToRenewCount > 0)
          _Row(
            label: 'Mandats à renouveler',
            value: '${alerts.mandatesToRenewCount}',
            valueColor: AgColors.error,
          ),
        for (final mandate in alerts.mandatesToRenew)
          _Row(
            label: mandate.reference,
            value: 'échéance le ${Formatters.dateLong(mandate.endsOn)}',
          ),
        if (alerts.certificatesToRenew > 0)
          _Row(
            label: 'Certificats à renouveler',
            value: '${alerts.certificatesToRenew}',
          ),
        if (alerts.reportsDue > 0)
          _Row(
            label: 'Comptes rendus à publier',
            value:
                '${alerts.reportsDue} (${Formatters.dateRange(alerts.reportsPeriodStart, alerts.reportsPeriodEnd)})',
          ),
      ],
    );
  }
}

class const ShortcutRows({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final messages = context.watch<MessagingUnreadViewModel>().state.dataOrNull;
    final notifications = context
        .watch<UnreadCountViewModel>()
        .state
        .dataOrNull;
    final navigator = Navigator.of(context);
    return AgRegistre(
      children: [
        _Row(
          label: 'Messagerie',
          value: messages == null
              ? 'Ouvrir'
              : messages.total == 0
              ? 'Aucun message non lu'
              : '${messages.total} non lu${messages.total > 1 ? 's' : ''}',
          onTap: () => RouterManager.go(navigator, RouteName.agencyMessages),
        ),
        _Row(
          label: 'Notifications',
          value: notifications == null || notifications == 0
              ? 'Aucune non lue'
              : '$notifications non lue${notifications > 1 ? 's' : ''}',
          onTap: () => RouterManager.go(navigator, RouteName.notifications),
        ),
      ],
    );
  }
}

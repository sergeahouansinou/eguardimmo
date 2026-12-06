import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/action_row.dart';
import '../../../core/widgets/amount_meter.dart';
import '../../../core/widgets/async_section.dart';
import '../../../core/widgets/coming_soon_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/status_pill.dart';
import '../../profiles/widgets/profile_home_scaffold.dart';
import '../models/installment.dart';
import '../models/tenant_intervention.dart';
import '../models/tenant_lease.dart';
import '../viewmodels/installments_viewmodel.dart';
import '../viewmodels/requests_viewmodel.dart';
import '../viewmodels/tenant_leases_viewmodels.dart';
import '../widgets/lease_card.dart';
import '../widgets/rent_cards.dart';

class const TenantHomeScreen({super.key}) extends StatelessWidget {
  static const comingSoon = [
    'Demande de congé : depuis votre espace web pour le moment',
    'Assurance, état des lieux et décompte de charges',
  ];

  @override
  Widget build(BuildContext context) {
    final rent = context.watch<InstallmentsViewModel>();
    final leases = context.watch<TenantLeasesViewModel>();
    final requests = context.watch<RequestsViewModel>();
    return ProfileHomeScaffold(
      onRefresh: () =>
          Future.wait([rent.load(), leases.load(), requests.load()]),
      children: [
        AsyncSection<List<Installment>>(
          title: 'Mon loyer',
          state: rent.state,
          onRetry: rent.load,
          emptyMessage: 'Aucune échéance appelée pour le moment.',
          isEmpty: (items) => items.isEmpty,
          builder: (context, _) => _RentSummary(rent: rent),
        ),
        AsyncSection<List<TenantLease>>(
          title: 'Mon logement',
          state: leases.state,
          onRetry: leases.load,
          emptyMessage: 'Aucun bail n’est rattaché à votre compte.',
          isEmpty: (items) => items.isEmpty,
          builder: (context, _) => _LeaseSummary(lease: leases.current!),
        ),
        AsyncSection<List<TenantIntervention>>(
          title: 'Mes demandes',
          state: requests.state,
          onRetry: requests.load,
          builder: (context, items) {
            final open = items.where((r) => r.state.isOpen).length;
            return _RequestsSummary(open: open);
          },
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel(title: 'Accès rapides'),
            RuledGroup(
              children: [
                NavTile(
                  icon: Icons.home_work_outlined,
                  title: 'Mes biens',
                  subtitle: 'Baux, conditions et occupants',
                  onTap: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.tenantLeases,
                  ),
                ),
                NavTile(
                  icon: Icons.receipt_long_rounded,
                  title: 'Loyers',
                  subtitle: 'Échéances, paiements et quittances',
                  onTap: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.tenantRent,
                  ),
                ),
                NavTile(
                  icon: Icons.build_circle_outlined,
                  title: 'Demandes d’intervention',
                  subtitle: 'Signaler un problème et suivre les demandes',
                  onTap: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.tenantRequests,
                  ),
                ),
                NavTile(
                  icon: Icons.folder_open_rounded,
                  title: 'Documents',
                  subtitle: 'Pièces partagées par votre agence',
                  onTap: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.tenantDocuments,
                  ),
                ),
              ],
            ),
          ],
        ),
        const ComingSoonCard(items: comingSoon),
      ],
    );
  }
}

class const _RentSummary({required final InstallmentsViewModel rent})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final next = rent.next;
    final balance = rent.balance;
    if (next == null) {
      return Text(
        'Toutes vos échéances sont soldées.',
        style: theme.textTheme.bodyMedium,
      );
    }
    final overdue = rent.overdueCount;
    final status = switch (overdue) {
      0 => ('À venir', PillTone.info),
      1 => ('En retard', PillTone.danger),
      _ => ('$overdue en retard', PillTone.danger),
    };
    final partial = switch ((next.paid, next.outstanding)) {
      (final paid?, final rest?) when paid.minor > 0 && rest.minor > 0 => (
        paid: paid,
        rest: rest,
      ),
      _ => null,
    };
    final onlyThisRent =
        partial != null &&
        !balance.incomplete &&
        balance.outstanding.length == 1 &&
        balance.outstanding.single == partial.rest;
    return RuledColumn(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      installmentTitle(next),
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(
                      'À régler avant le ${Formatters.dateLong(next.dueDate)} · ${next.total.text} appelés',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusPill(label: status.$1, tone: status.$2),
            ],
          ),
        ),
        if (partial case (:final paid, :final rest))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: AmountMeter(
              ratio: paid.minor / next.total.minor,
              doneLabel: 'Payé',
              doneValue: paid.text,
              restLabel: onlyThisRent ? 'Reste dû' : 'Reste sur ce loyer',
              restValue: rest.text,
            ),
          ),
        if (!onlyThisRent)
          KeyValueRow(
            label: 'Reste dû',
            value: balance.outstanding.isEmpty
                ? (balance.incomplete ? 'Non disponible' : 'Aucun')
                : balance.outstanding.map((m) => m.text).join(' + '),
            emphasized: true,
          ),
        if (balance.incomplete && balance.outstanding.isNotEmpty)
          Text(
            'Le reste dû de certaines échéances n’est pas disponible.',
            style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
          ),
        _Actions(
          left: balance.outstanding.isEmpty
              ? null
              : TextButton(
                  onPressed: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.tenantPayRent,
                    arguments: ResourceArgs(next.lease.id),
                  ),
                  child: const Text('Payer en ligne'),
                ),
          right: TextButton(
            onPressed: () =>
                Navigator.pushNamed<Object?>(context, RouteName.tenantRent),
            child: const Text('Mes loyers'),
          ),
        ),
      ],
    );
  }
}

class const _Actions({final Widget? left, final Widget? right})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xxs),
    child: ActionRow(children: [left ?? const SizedBox.shrink(), ?right]),
  );
}

class const _LeaseSummary({required final TenantLease lease})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unit = lease.mainUnit;
    return InkWell(
      onTap: () => Navigator.pushNamed<Object?>(
        context,
        RouteName.tenantLease,
        arguments: ResourceArgs(lease.id),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Text(leaseTitle(lease), style: theme.textTheme.labelLarge),
                  Text(
                    [
                      if (unit != null) unit.address.oneLine,
                      '${lease.phase.label} · ${lease.agencyName}',
                    ].join('\n'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSpacing.icon,
              color: context.palette.textSubtle,
            ),
          ],
        ),
      ),
    );
  }
}

class const _RequestsSummary({required final int open})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            open == 0
                ? 'Aucune demande en cours.'
                : '$open demande${open > 1 ? 's' : ''} en cours.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pushNamed<Object?>(context, RouteName.tenantNewRequest),
          child: const Text('Signaler'),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/router_manager.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/nav_tile.dart';
import '../../../../core/widgets/stat_tile.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../notifications/viewmodels/unread_count_viewmodel.dart';
import '../models/home_blocks.dart';
import '../viewmodels/agency_home_viewmodels.dart';

String _plural(int count, String one, String many) =>
    count > 1 ? '$count $many' : '$count $one';

/// Accès directs à la messagerie et aux notifications, avec ce qui attend.
class const HomeShortcuts({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final messages = context.watch<MessagingUnreadViewModel>().state.dataOrNull;
    final notifications = context
        .watch<UnreadCountViewModel>()
        .state
        .dataOrNull;
    final navigator = Navigator.of(context);
    return Column(
      spacing: AppSpacing.sm,
      children: [
        NavTile(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Messagerie',
          subtitle: messages == null
              ? 'Locataires, propriétaires et équipe'
              : messages.total == 0
              ? 'Aucun message non lu'
              : _plural(messages.total, 'message non lu', 'messages non lus'),
          onTap: () => RouterManager.go(navigator, RouteName.agencyMessages),
        ),
        NavTile(
          icon: Icons.notifications_none_rounded,
          title: 'Notifications',
          subtitle: notifications == null || notifications == 0
              ? 'Aucune notification non lue'
              : _plural(
                  notifications,
                  'notification non lue',
                  'notifications non lues',
                ),
          onTap: () => RouterManager.go(navigator, RouteName.notifications),
        ),
      ],
    );
  }
}

class const ParkHealthBody({
  super.key,
  required final ParkHealth park,
  final LandlordCounters? counters,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatTilePair(
          left: StatTile(
            label: 'Occupation',
            value: park.occupationText ?? '—',
            detail: '${park.rented} loués sur ${park.units} lots',
          ),
          right: StatTile(
            label: 'Lots vacants',
            value: '${park.vacant}',
            detail: park.vacant == 0 ? 'Parc complet' : 'à relouer',
            detailTone: park.vacant == 0 ? PillTone.success : PillTone.warning,
          ),
        ),
        KeyValueRow(label: 'Sous mandat', value: '${park.underMandate}'),
        if (park.onNotice > 0)
          KeyValueRow(label: 'Congés donnés', value: '${park.onNotice}'),
        if (counters != null) ...[
          KeyValueRow(
            label: 'Baux se terminant sous 90 jours',
            value: '${counters!.leasesEnding}',
          ),
          KeyValueRow(
            label: 'Interventions ouvertes',
            value: '${counters!.openInterventions}',
          ),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () =>
                RouterManager.go(navigator, RouteName.agencyPortfolio),
            child: const Text('Voir le parc'),
          ),
        ),
      ],
    );
  }
}

class const SpendBody({super.key, required final MonthSpend spend})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatTilePair(
          left: StatTile(label: 'Recettes', value: spend.revenue.text),
          right: StatTile(label: 'Dépenses', value: spend.expenses.text),
        ),
        KeyValueRow(
          label: 'Résultat avant financement',
          value: spend.net.text,
          tone: spend.net.minor < 0 ? PillTone.danger : null,
        ),
      ],
    );
  }
}

class const WeekBody({super.key, required final List<WeekEvent> events})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final now = context.read<AppClock>().now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final event in events.take(5))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, style: theme.textTheme.labelLarge),
                Text(
                  [
                    event.kindLabel,
                    event.startsAt == null
                        ? Formatters.dateLong(DateTime.parse(event.day))
                        : Formatters.shortDateTime(
                            event.startsAt!.toLocal(),
                            now: now,
                          ),
                    ?event.place,
                  ].join(' · '),
                  style: muted,
                ),
              ],
            ),
          ),
        if (events.length > 5)
          Text('et ${events.length - 5} autres cette semaine', style: muted),
      ],
    );
  }
}

class const LiveBody({super.key, required final List<LiveEntry> entries})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final now = context.read<AppClock>().now();
    final navigator = Navigator.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.label, style: theme.textTheme.labelLarge),
                Text(
                  [
                    ?entry.actor,
                    Formatters.shortDateTime(
                      entry.occurredAt.toLocal(),
                      now: now,
                    ),
                  ].join(' · '),
                  style: muted,
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () =>
                RouterManager.go(navigator, RouteName.agencyActivity),
            child: const Text('Voir le journal'),
          ),
        ),
      ],
    );
  }
}

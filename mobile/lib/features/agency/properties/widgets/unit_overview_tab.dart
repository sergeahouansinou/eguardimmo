import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/occupancy.dart';
import '../models/unit_characteristics.dart';
import '../viewmodels/unit_viewmodel.dart';
import 'tag_wrap.dart';
import 'unit_labels.dart';

class const UnitOverviewTab({
  super.key,
  required final UnitPage page,
  required final Future<void> Function() onRefresh,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unit = page.unit;
    final occupancy = page.occupancy;
    final characteristics = UnitCharacteristics.readable(
      unit.type.sense,
      unit.characteristics,
    );
    final parent = page.parent;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          Text(unit.title, style: Theme.of(context).textTheme.titleLarge),
          if (error case final message?) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage(message: message),
          ],
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel(title: 'Lot'),
          RuledFacts(
            children: [
              KeyValueRow(label: 'Référence', value: unit.reference),
              KeyValueRow(label: 'Type', value: unit.type.label),
              if (unit.floor case final floor?)
                KeyValueRow(label: 'Étage', value: floorLabel(floor)),
              if (unit.surfaceHundredths case final surface?)
                KeyValueRow(
                  label: 'Surface',
                  value: Formatters.surface(surface),
                ),
              if (parent != null)
                KeyValueRow(label: 'Annexe de', value: parent.reference),
              KeyValueRow(
                label: 'Statut',
                value: unit.isArchived ? 'Archivé' : 'Actif',
                tone: unit.isArchived ? PillTone.neutral : PillTone.success,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Bien'),
          RuledItem(
            position: RuledPosition.only,
            child: InfoCard(
              onTap: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyProperty,
                arguments: ResourceArgs(unit.propertyId),
              ),
              semanticLabel: 'Ouvrir le bien ${unit.propertyName}',
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      unit.propertyName,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AppSpacing.icon,
                    color: context.palette.textMuted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Occupation'),
          if (occupancy != null)
            _OccupancyCard(occupancy)
          else if (unit.isArchived)
            Text(
              'Ce lot est archivé : il n’est plus proposé à la location.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else if (page.occupancyNotice case final notice?)
            InlineMessage(message: notice, tone: PillTone.warning),
          if (characteristics.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.section),
            const SectionLabel(title: 'Caractéristiques'),
            RuledFacts(
              children: [
                for (final (label, value) in characteristics)
                  KeyValueRow(label: label, value: value),
              ],
            ),
          ],
          if (page.detail.tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.section),
            const SectionLabel(title: 'Étiquettes'),
            TagWrap(page.detail.tags),
          ],
          if (page.fields.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.section),
            const SectionLabel(title: 'Informations complémentaires'),
            RuledFacts(
              children: [
                for (final field in page.fields)
                  KeyValueRow(label: field.label, value: field.text),
              ],
            ),
          ],
          if (page.fieldsNotice case final notice?) ...[
            const SizedBox(height: AppSpacing.section),
            InlineMessage(message: notice, tone: PillTone.warning),
          ],
        ],
      ),
    );
  }
}

class const _OccupancyCard(final Occupancy occupancy) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lease = occupancy.lease;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final since = occupancy.since;
    if (lease == null) {
      return RuledItem(
        position: RuledPosition.only,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              const StatusPill(label: 'Libre', tone: PillTone.warning),
              if (since != null)
                Text(
                  'Libre depuis le ${Formatters.dateLong(since)}',
                  style: muted,
                ),
            ],
          ),
        ),
      );
    }
    return RuledItem(
      position: RuledPosition.only,
      child: InfoCard(
        onTap: () => Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyLease,
          arguments: ResourceArgs(lease.id),
        ),
        semanticLabel: 'Ouvrir le bail ${lease.reference}',
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      const StatusPill(label: 'Loué', tone: PillTone.success),
                      if (lease.phase case final phase?)
                        StatusPill(label: phase.label),
                    ],
                  ),
                  Text(lease.reference, style: theme.textTheme.labelLarge),
                  if (lease.tenants.isNotEmpty)
                    Text(lease.tenantNames, style: muted),
                  Text(
                    'Depuis le ${Formatters.dateLong(lease.startsOn)}',
                    style: muted,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSpacing.icon,
              color: context.palette.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

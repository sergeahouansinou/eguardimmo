import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../maintenance/widgets/journal_badges.dart';
import '../../shared/planche/planche.dart';
import '../models/maintenance_plan.dart';

String _day(DateTime? day) => day == null ? '—' : Formatters.dateLong(day);

List<PlancheBadge> planBadges(MaintenancePlan plan) => [
  PlancheBadge(label: plan.frequency.label, tone: PlancheTone.info),
  journalPriorityBadge(plan.priority),
  PlancheBadge(
    label: plan.isActive ? 'Actif' : 'Inactif',
    tone: plan.isActive ? PlancheTone.ok : PlancheTone.neutral,
  ),
  if (plan.isOverdue)
    const PlancheBadge(label: 'En retard', tone: PlancheTone.danger),
];

class const PlanSummary(final MaintenancePlan plan, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        PlancheBadgeRow(
          badges: planBadges(plan),
          trailing: Align(
            alignment: Alignment.centerRight,
            child: Text(
              plan.reference,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PlancheText.t3,
            ),
          ),
        ),
        Text(
          plan.title,
          style: PlancheText.heading.copyWith(fontSize: 15, height: 21 / 15),
        ),
      ],
    ),
  );
}

class const PlanInfo(final MaintenancePlan plan, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: PlancheKvrList(
      rows: [
        ('Titre', plan.title),
        ('Description', plan.description ?? '—'),
        (
          'Durée estimée',
          plan.estimatedMinutes == null ? '—' : '${plan.estimatedMinutes} min',
        ),
        ('Assigné à', plan.assigneeName ?? 'Non assigné'),
      ],
    ),
  );
}

/// Carte cliquable de l'équipement entretenu.
class const PlanEquipmentCard({
  super.key,
  required final PlanEquipment equipment,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    boxed: true,
    onTap: onTap,
    child: Semantics(
      button: true,
      label: '${equipment.name}, ${equipment.caption}',
      excludeSemantics: true,
      child: Row(
        spacing: 12,
        children: [
          const PlancheIco(icon: PlancheIcons.box),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(equipment.name, style: PlancheText.t1),
                Text(equipment.caption, style: PlancheText.t2),
              ],
            ),
          ),
          const Icon(
            PlancheIcons.chevron,
            size: 15,
            color: PlancheColors.chevron,
          ),
        ],
      ),
    ),
  );
}

class const PlanSchedule(final MaintenancePlan plan, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: Column(
      children: [
        PlancheKvr(label: 'Fréquence', value: plan.frequency.label),
        PlancheKvr(
          label: 'Prochaine échéance',
          value: _day(plan.nextDueOn),
          valueColor: plan.isOverdue ? PlancheColors.error : null,
        ),
        PlancheKvr(
          label: 'Dernière exécution',
          value: _day(plan.lastRunOn),
          divider: false,
        ),
      ],
    ),
  );
}

class const PlanChecklist(final List<PlanChecklistItem> items, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: Column(
      children: [
        for (final item in items)
          PlancheCheckRow(
            label: item.label,
            checked: item.done,
            onChanged: null,
          ),
      ],
    ),
  );
}

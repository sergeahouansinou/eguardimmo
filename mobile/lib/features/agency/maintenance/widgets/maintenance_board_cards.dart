import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../equipment/models/equipment.dart';
import '../../equipment/widgets/equipment_badges.dart';
import '../../maintenance_plans/models/maintenance_plan.dart';
import '../../models/agency_intervention.dart';
import '../../shared/planche/planche.dart';
import 'journal_badges.dart';

Widget _metaRow(List<Widget> metas, {Widget? trailing}) => Row(
  crossAxisAlignment: CrossAxisAlignment.center,
  spacing: 8,
  children: [
    Expanded(child: Wrap(spacing: 10, runSpacing: 2, children: metas)),
    ?trailing,
  ],
);

Widget _refText(String reference) => Align(
  alignment: Alignment.centerRight,
  child: Text(
    reference,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: PlancheText.t3,
  ),
);

/// Ligne du journal : statut, nature, retard et référence ; titre, lot ; date,
/// prestataire et priorité.
class const JournalCard({
  super.key,
  required final AgencyIntervention intervention,
  required final String nature,
  required final bool overdue,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final date = intervention.dueOn ?? intervention.reportedOn;
    return PlancheRegisterCard(
      onTap: onTap,
      semanticLabel: intervention.title,
      children: [
        PlancheBadgeRow(
          badges: [
            journalStatusBadge(intervention.status),
            PlancheBadge(label: nature),
            if (overdue)
              const PlancheBadge(label: 'En retard', tone: PlancheTone.danger),
          ],
          trailing: _refText(intervention.reference),
        ),
        Text(
          intervention.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: PlancheText.t1,
        ),
        Text(
          intervention.unitLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PlancheText.t2,
        ),
        _metaRow([
          PlancheMeta(
            text: Formatters.dateLong(date),
            icon: PlancheIcons.calendar,
          ),
          PlancheMeta(
            text: intervention.supplierName ?? 'Non assigné',
            icon: PlancheIcons.person,
          ),
        ], trailing: journalPriorityBadge(intervention.priority)),
      ],
    );
  }
}

class const EquipmentCard({
  super.key,
  required final Equipment equipment,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheRegisterCard(
    onTap: onTap,
    semanticLabel: equipment.name,
    children: [
      PlancheBadgeRow(
        badges: [
          equipmentStatusBadge(equipment.status),
          equipmentCategoryBadge(equipment.category),
        ],
        trailing: _refText(equipment.reference),
      ),
      Text(
        equipment.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: PlancheText.t1,
      ),
      _metaRow([
        PlancheMeta(text: equipment.locationLabel, icon: PlancheIcons.building),
        if (equipment.brand != null)
          PlancheMeta(text: equipment.brand!, icon: PlancheIcons.tag),
      ]),
    ],
  );
}

class const PlanCard({
  super.key,
  required final MaintenancePlan plan,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheRegisterCard(
    onTap: onTap,
    semanticLabel: plan.title,
    children: [
      PlancheBadgeRow(
        badges: [
          PlancheBadge(label: plan.frequency.label, tone: PlancheTone.info),
          PlancheBadge(
            label: plan.isActive ? 'Actif' : 'Inactif',
            tone: plan.isActive ? PlancheTone.ok : PlancheTone.neutral,
          ),
          if (plan.isOverdue)
            const PlancheBadge(label: 'En retard', tone: PlancheTone.danger),
        ],
        trailing: _refText(plan.reference),
      ),
      Text(
        plan.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: PlancheText.t1,
      ),
      Text(
        plan.equipment.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: PlancheText.t2,
      ),
      _metaRow([
        PlancheMeta(
          text: plan.nextDueOn == null
              ? '—'
              : Formatters.dateLong(plan.nextDueOn!),
          icon: PlancheIcons.calendar,
        ),
        PlancheMeta(
          text: plan.assigneeName ?? 'Non assigné',
          icon: PlancheIcons.person,
        ),
      ], trailing: journalPriorityBadge(plan.priority)),
    ],
  );
}

import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../maintenance/widgets/journal_badges.dart';
import '../../shared/planche/planche.dart';
import '../models/equipment.dart';
import 'equipment_badges.dart';

String _day(DateTime? day) => day == null ? '—' : Formatters.dateLong(day);

/// En-tête de la fiche : statut, catégorie, référence puis nom.
class const EquipmentSummary(final Equipment equipment, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        PlancheBadgeRow(
          badges: [
            equipmentStatusBadge(equipment.status),
            equipmentCategoryBadge(equipment.category),
          ],
          trailing: Align(
            alignment: Alignment.centerRight,
            child: Text(
              equipment.reference,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PlancheText.t3,
            ),
          ),
        ),
        Text(
          equipment.name,
          style: PlancheText.heading.copyWith(fontSize: 15, height: 21 / 15),
        ),
      ],
    ),
  );
}

class const EquipmentInfo(final Equipment equipment, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: PlancheKvrList(
      rows: [
        ('Nom', equipment.name),
        ('Marque', equipment.brand ?? '—'),
        ('Modèle', equipment.model ?? '—'),
        ('N° de série', equipment.serialNumber ?? '—'),
        ('Installation', _day(equipment.installedOn)),
        ('Fin de garantie', _day(equipment.warrantyEndsOn)),
        ('Dernière maintenance', _day(equipment.lastMaintenanceOn)),
        ('Prochaine maintenance', _day(equipment.nextMaintenanceOn)),
      ],
    ),
  );
}

class const EquipmentLocation(final Equipment equipment, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: PlancheKvrList(
      rows: [
        ('Bien', equipment.propertyName),
        (
          'Unité',
          equipment.unitReference == null
              ? '—'
              : '${equipment.propertyName} · ${equipment.unitReference}',
        ),
      ],
    ),
  );
}

/// Interventions rattachées à l'équipement ; chaque ligne ouvre la fiche
/// d'intervention.
class const EquipmentInterventions({
  super.key,
  required final List<EquipmentIntervention> interventions,
  required final ValueChanged<EquipmentIntervention> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (interventions.isEmpty) {
      return const PlancheEmpty(
        title: 'Aucune intervention liée',
        message:
            'Les interventions rattachées à cet équipement apparaissent ici.',
        icon: PlancheIcons.wrench,
      );
    }
    return PlancheRegister(
      children: [
        for (final intervention in interventions)
          PlancheListItem(
            title: intervention.title,
            subtitle:
                '${intervention.reference} · ${Formatters.dateLong(intervention.date)}',
            trailing: journalStatusBadge(intervention.status),
            onTap: () => onOpen(intervention),
          ),
      ],
    );
  }
}

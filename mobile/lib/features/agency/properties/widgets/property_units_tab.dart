import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/utils/formatters.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../models/lot_unit_status.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import 'lot_blocks.dart';
import 'lot_icons.dart';

/// Lots actifs du bien en lignes de registre, avec accès à la liste complète
/// et à la création en série.
class const PropertyUnitsTab({
  super.key,
  required final String propertyId,
  required final List<UnitRow> rows,
  required final bool canCreate,
  required final VoidCallback onBulk,
}) extends StatelessWidget {
  String _subtitle(UnitRow row, Map<String, String> byId) {
    final unit = row.unit;
    final parent = unit.parentUnitId == null ? null : byId[unit.parentUnitId];
    final floor = unit.floor;
    final surface = unit.surfaceHundredths;
    final parts = [
      if (parent != null) 'Annexe de $parent',
      if (parent == null && floor != null) _floor(floor),
      if (surface != null) Formatters.surface(surface),
      if (row.occupancy?.lease case final lease? when lease.tenants.isNotEmpty)
        lease.tenantNames,
    ];
    return parts.isEmpty ? unit.type.label : parts.join(' · ');
  }

  static String _floor(int floor) => switch (floor) {
    0 => 'Rez-de-chaussée',
    1 => '1er étage',
    < 0 => 'Niveau $floor',
    _ => '${floor}e étage',
  };

  @override
  Widget build(BuildContext context) {
    final byId = {for (final row in rows) row.unit.id: row.unit.reference};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          rows.length == 1 ? '1 lot actif' : '${rows.length} lots actifs',
          style: AgText.of(12, 16, color: AgColors.muted),
        ),
        if (rows.isEmpty)
          const AgEmpty(
            title: 'Aucun lot actif',
            icon: LotIcons.lots,
            message: 'Créez le premier lot de ce bien.',
          )
        else
          AgRegistre(
            children: [
              for (final row in rows)
                _LotLine(
                  row: row,
                  subtitle: _subtitle(row, byId),
                  onTap: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.agencyUnit,
                    arguments: ResourceArgs(row.unit.id),
                  ),
                ),
            ],
          ),
        LotTextLink(
          label: 'Voir tous les lots',
          onTap: () => Navigator.pushNamed<Object?>(
            context,
            RouteName.agencyPropertyUnits,
            arguments: ResourceArgs(propertyId),
          ),
        ),
        if (canCreate)
          LotTextLink(
            label: 'Créer des lots en masse',
            icon: LotIcons.plusCircle,
            onTap: onBulk,
          ),
      ],
    );
  }
}

class const _LotLine({
  required final UnitRow row,
  required final String subtitle,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unit = row.unit;
    final status = LotUnitStatus.of(row);
    final parking = unit.type.semanticKey == 'parking';
    return Semantics(
      button: true,
      label:
          '${unit.reference} ${unit.type.label}, $subtitle'
          '${status == null ? '' : ', ${status.label}'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Icon(
                  parking ? LotIcons.parking : LotIcons.rooms,
                  size: 20,
                  color: AgColors.muted,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${unit.reference} · ${unit.type.label}',
                        style: AgText.of(14, 20, weight: FontWeight.w600),
                      ),
                      Text(subtitle, style: AgText.small),
                    ],
                  ),
                ),
                if (status != null)
                  Flexible(
                    child: Text(
                      status.label,
                      textAlign: TextAlign.right,
                      style: AgText.of(
                        12,
                        16,
                        weight: FontWeight.w600,
                        color: status.tone.color,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

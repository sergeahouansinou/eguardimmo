import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection.dart';
import '../models/inspection_row.dart';
import 'inspection_badges.dart';

/// Carte d'un état des lieux de la liste (`.ec`) : sens, statut et écarts,
/// nombre d'éléments, puis lot, adresse, locataire et date.
class const InspectionRowCard(
  final InspectionRow row, {
  super.key,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final conformity = row.kind == InspectionKind.exit
        ? conformityBadge(row.exitMatchesEntry)
        : null;
    return PlancheEntityCard(
      onTap: onTap,
      badges: PlancheBadgeRow(
        badges: [
          inspectionKindBadge(row.kind),
          inspectionStatusBadge(row.status),
          ?conformity,
        ],
      ),
      note: row.countLabel,
      title: row.title,
      subtitle: row.addressLine,
      footLeft: row.tenantsLabel,
      footRight: Formatters.dateLong(row.performedOn),
    );
  }
}

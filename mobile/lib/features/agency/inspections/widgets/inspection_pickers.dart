import 'package:flutter/material.dart';

import '../../models/portfolio.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection.dart';
import '../models/inspection_lease.dart';

Future<T?> _sheet<T>(
  BuildContext context, {
  required String title,
  required List<Widget> Function(BuildContext sheet) options,
  bool closeRow = false,
}) => showPlancheSheet<T>(
  context,
  maxHeightFactor: .75,
  pinnedHeader: true,
  builder: (sheet) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSheetTitle(title),
        Flexible(
          child: SingleChildScrollView(child: Column(children: options(sheet))),
        ),
        if (closeRow)
          PlancheSheetOption(
            label: 'Fermer',
            icon: PlancheIcons.closeCircle,
            muted: true,
            onTap: () => Navigator.of(sheet).pop(),
          ),
      ],
    ),
  ),
);

Future<InspectionKind?> pickInspectionKind(
  BuildContext context,
  InspectionKind current,
) => _sheet<InspectionKind>(
  context,
  title: 'Type d’état des lieux',
  options: (sheet) => [
    PlancheSheetOption(
      label: 'État des lieux d’entrée',
      sub: 'Remise des clés, complément sous 10 jours',
      icon: PlancheIcons.homeFill,
      selected: current == InspectionKind.entry,
      showCheck: true,
      onTap: () => Navigator.of(sheet).pop(InspectionKind.entry),
    ),
    PlancheSheetOption(
      label: 'État des lieux de sortie',
      sub: 'Comparaison avec l’entrée et restitution du dépôt',
      icon: PlancheIcons.exit,
      selected: current == InspectionKind.exit,
      showCheck: true,
      onTap: () => Navigator.of(sheet).pop(InspectionKind.exit),
    ),
  ],
);

PlancheBadge leaseStateBadge(InspectionLease lease) => switch (lease.phase) {
  AgencyLeasePhase.draft => const PlancheBadge(
    label: 'Brouillon',
    tone: PlancheTone.warning,
  ),
  AgencyLeasePhase.running => const PlancheBadge(
    label: 'Actif',
    tone: PlancheTone.ok,
  ),
  final other => PlancheBadge(label: other.label, tone: PlancheTone.info),
};

Future<InspectionLease?> pickInspectionLease(
  BuildContext context,
  List<InspectionLease> leases,
  InspectionLease? current,
) => _sheet<InspectionLease>(
  context,
  title: 'Choisir un bail',
  closeRow: true,
  options: (sheet) => [
    for (final lease in leases)
      Semantics(
        button: true,
        selected: lease.id == current?.id,
        label: '${lease.tenantsLabel}, ${lease.title}, ${lease.reference}',
        excludeSemantics: true,
        child: InkWell(
          onTap: () => Navigator.of(sheet).pop(lease),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            color: lease.id == current?.id ? PlancheColors.accentTint : null,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              spacing: 12,
              children: [
                const PlancheThumb(size: 40),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lease.tenantsLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PlancheText.t1,
                      ),
                      Text(
                        '${lease.title} · ${lease.reference}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PlancheText.t2,
                      ),
                    ],
                  ),
                ),
                leaseStateBadge(lease),
              ],
            ),
          ),
        ),
      ),
  ],
);

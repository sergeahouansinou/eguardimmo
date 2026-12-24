import 'package:flutter/material.dart';

import '../../planning/models/planning_member.dart';
import '../../shared/lookup_models.dart';
import '../../shared/planche/planche.dart';

Future<T?> _pick<T>(
  BuildContext context, {
  required String title,
  required List<Widget> Function(BuildContext sheet) options,
}) => showPlancheSheet<T>(
  context,
  maxHeightFactor: .7,
  builder: (sheet) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSheetTitle(title),
        Flexible(
          child: SingleChildScrollView(child: Column(children: options(sheet))),
        ),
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

/// Retourne le bien choisi ; fermer la feuille ne change rien (null).
Future<PropertyOption?> pickProperty(
  BuildContext context,
  List<PropertyOption> properties,
  PropertyOption? current,
) => _pick<PropertyOption>(
  context,
  title: 'Sélectionner une propriété',
  options: (sheet) => [
    for (final property in properties)
      PlancheSheetOption(
        label: '${property.name} · ${property.city}',
        icon: PlancheIcons.building,
        selected: property.id == current?.id,
        onTap: () => Navigator.of(sheet).pop(property),
      ),
  ],
);

typedef UnitChoice = ({UnitOption? unit});

Future<UnitChoice?> pickUnit(
  BuildContext context,
  List<UnitOption> units,
  UnitOption? current,
) => _pick<UnitChoice>(
  context,
  title: 'Sélectionner une unité',
  options: (sheet) => [
    PlancheSheetOption(
      label: 'Aucune unité spécifique',
      icon: PlancheIcons.bed,
      selected: current == null,
      onTap: () => Navigator.of(sheet).pop((unit: null)),
    ),
    for (final unit in units)
      PlancheSheetOption(
        label: unit.reference,
        icon: PlancheIcons.bed,
        selected: unit.id == current?.id,
        onTap: () => Navigator.of(sheet).pop((unit: unit)),
      ),
  ],
);

typedef AssigneeChoice = ({PlanningMember? member});

Future<AssigneeChoice?> pickAssignee(
  BuildContext context,
  List<PlanningMember> members,
  PlanningMember? current,
) => _pick<AssigneeChoice>(
  context,
  title: 'Assigner à',
  options: (sheet) => [
    PlancheSheetOption(
      label: 'Non assigné',
      icon: PlancheIcons.person,
      selected: current == null,
      onTap: () => Navigator.of(sheet).pop((member: null)),
    ),
    for (final member in members)
      PlancheSheetOption(
        label: member.name,
        sub: member.roleLabel,
        icon: PlancheIcons.person,
        selected: member.userId == current?.userId,
        onTap: () => Navigator.of(sheet).pop((member: member)),
      ),
  ],
);

import 'package:flutter/material.dart';

import '../../forms/select_field.dart';
import '../../planning/models/planning_member.dart';
import '../../shared/lookup_models.dart';

/// Retourne le bien choisi ; fermer la feuille ne change rien (null).
Future<PropertyOption?> pickProperty(
  BuildContext context,
  List<PropertyOption> properties,
  PropertyOption? current,
) async {
  final picked = await showSelectSheet<PropertyOption>(
    context,
    title: 'Sélectionner une propriété',
    selected: properties.where((p) => p.id == current?.id).firstOrNull,
    searchFrom: 1,
    options: [
      for (final property in properties)
        SelectOption(
          value: property,
          label: '${property.name} · ${property.city}',
        ),
    ],
  );
  return picked?.value;
}

typedef UnitChoice = ({UnitOption? unit});

Future<UnitChoice?> pickUnit(
  BuildContext context,
  List<UnitOption> units,
  UnitOption? current,
) async {
  final picked = await showSelectSheet<UnitOption?>(
    context,
    title: 'Sélectionner une unité',
    selected: units.where((u) => u.id == current?.id).firstOrNull,
    options: [
      const SelectOption(value: null, label: 'Aucune unité spécifique'),
      for (final unit in units)
        SelectOption(value: unit, label: unit.reference),
    ],
  );
  return picked == null ? null : (unit: picked.value);
}

typedef AssigneeChoice = ({PlanningMember? member});

Future<AssigneeChoice?> pickAssignee(
  BuildContext context,
  List<PlanningMember> members,
  PlanningMember? current,
) async {
  final picked = await showSelectSheet<PlanningMember?>(
    context,
    title: 'Assigner à',
    selected: members.where((m) => m.userId == current?.userId).firstOrNull,
    searchFrom: 1,
    options: [
      const SelectOption(value: null, label: 'Non assigné'),
      for (final member in members)
        SelectOption(value: member, label: member.name, hint: member.roleLabel),
    ],
  );
  return picked == null ? null : (member: picked.value);
}

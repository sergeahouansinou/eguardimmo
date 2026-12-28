import 'package:flutter/material.dart';

import '../../forms/select_field.dart';
import '../../shared/planche/planche.dart';
import '../models/incident.dart';
import '../models/incident_enums.dart';

enum IncidentAction() {
  status,
  intervention,
  task,
  delete,
}

Widget _frame(
  BuildContext sheet,
  String title,
  List<Widget> options, {
  bool close = false,
}) => SafeArea(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PlancheSheetTitle(title),
      Flexible(
        child: SingleChildScrollView(child: Column(children: options)),
      ),
      if (close)
        PlancheSheetOption(
          label: 'Fermer',
          icon: PlancheIcons.close,
          muted: true,
          onTap: () => Navigator.of(sheet).pop(),
        ),
    ],
  ),
);

Future<IncidentAction?> showIncidentActions(BuildContext context) =>
    showPlancheSheet<IncidentAction>(
      context,
      builder: (sheet) => _frame(sheet, 'Actions', [
        PlancheSheetOption(
          label: 'Changer le statut',
          icon: PlancheIcons.flagFill,
          iconColor: PlancheColors.accent,
          onTap: () => Navigator.of(sheet).pop(IncidentAction.status),
        ),
        PlancheSheetOption(
          label: 'Ouvrir une intervention',
          icon: PlancheIcons.wrench,
          onTap: () => Navigator.of(sheet).pop(IncidentAction.intervention),
        ),
        PlancheSheetOption(
          label: 'Créer une tâche corrective',
          icon: PlancheIcons.seal,
          onTap: () => Navigator.of(sheet).pop(IncidentAction.task),
        ),
        PlancheSheetOption(
          label: 'Supprimer l’incident',
          icon: PlancheIcons.trash,
          danger: true,
          onTap: () => Navigator.of(sheet).pop(IncidentAction.delete),
        ),
      ], close: true),
    );

Future<IncidentStatus?> showIncidentStatusSheet(
  BuildContext context,
  IncidentStatus current,
) => showPlancheSheet<IncidentStatus>(
  context,
  builder: (sheet) => _frame(sheet, 'Statut de l’incident', [
    for (final status in IncidentStatus.values)
      PlancheSheetOption(
        label: status.label,
        icon: PlancheIcons.flagFill,
        iconColor: status.dot,
        selected: status == current,
        onTap: () => Navigator.of(sheet).pop(status),
      ),
  ]),
);

Future<InspectionElement?> showElementSheet(
  BuildContext context,
  List<InspectionElement> elements,
  InspectionElement? current,
) async {
  if (elements.isEmpty) {
    return showPlancheSheet<InspectionElement>(
      context,
      builder: (sheet) => _frame(sheet, 'Sélectionner un élément', [
        const PlancheEmpty(
          title: 'Aucun élément disponible',
          message: 'Les éléments d’inspection apparaissent ici après un état des lieux.',
          icon: PlancheIcons.box,
        ),
      ]),
    );
  }
  final picked = await showSelectSheet<InspectionElement>(
    context,
    title: 'Sélectionner un élément',
    selected: elements.where((e) => e.id == current?.id).firstOrNull,
    options: [
      for (final element in elements)
        SelectOption(
          value: element,
          label: element.label,
          hint: _subtitle(element),
        ),
    ],
  );
  return picked?.value;
}

Future<IncidentPriority?> showPrioritySheet(
  BuildContext context,
  IncidentPriority? current,
) => showPlancheSheet<IncidentPriority>(
  context,
  builder: (sheet) => _frame(sheet, 'Niveau de priorité', [
    for (final priority in IncidentPriority.values)
      PlancheSheetOption(
        label: priority.label,
        icon: PlancheIcons.flagFill,
        iconColor: priority.flag,
        selected: priority == current,
        onTap: () => Navigator.of(sheet).pop(priority),
      ),
  ]),
);

String? _subtitle(InspectionElement element) {
  final parts = [?element.condition?.label, ?element.unitReference];
  return parts.isEmpty ? null : parts.join(' · ');
}

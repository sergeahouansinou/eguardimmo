import 'package:flutter/material.dart';

import '../../equipment/models/equipment.dart';
import '../../maintenance_plans/models/maintenance_plan.dart';
import '../models/maintenance_new.dart';
import '../viewmodels/maintenance_new_viewmodel.dart';
import 'new_checklist_field.dart';
import 'new_form_fields.dart';
import 'pick_sheet.dart';

List<PickOption<Equipment>> _equipmentOptions(MaintenanceReferences refs) => [
  for (final equipment in refs.equipment)
    PickOption(
      value: equipment,
      label: equipment.name,
      sub: equipment.reference,
    ),
];

/// Champs du type « Intervention ».
List<Widget> interventionFields(
  BuildContext context,
  MaintenanceNewViewModel model,
  MaintenanceReferences refs,
) => [
  NewPickField(
    label: 'Lot',
    required: true,
    value: model.unit?.title,
    error: model.unitError,
    onTap: () async {
      final picked = await showPickSheet(
        context,
        title: 'Lot',
        selected: model.unit,
        emptyMessage: 'Aucun lot dans cette agence.',
        options: [
          for (final unit in refs.units)
            PickOption(
              value: unit,
              label: unit.propertyName,
              sub: unit.reference,
            ),
        ],
      );
      if (picked != null) model.selectUnit(picked);
    },
  ),
  NewPickField(
    label: 'Nature',
    required: true,
    value: model.nature?.label,
    error: model.natureError,
    onTap: () async {
      final picked = await showPickSheet(
        context,
        title: 'Nature',
        selected: model.nature,
        options: [
          for (final nature in refs.natures)
            PickOption(value: nature, label: nature.label),
        ],
      );
      if (picked != null) model.selectNature(picked);
    },
  ),
  const NewTextField(
    field: NewField.title,
    label: 'Titre',
    hint: 'Ex. Entretien annuel de la chaudière',
    required: true,
  ),
  const NewTextField(
    field: NewField.description,
    label: 'Description',
    hint: 'Décrivez l’intervention…',
    required: true,
    area: true,
    maxLength: 1000,
  ),
  NewPickField(
    label: 'Équipement concerné',
    value: model.equipment?.name,
    onTap: () async {
      final picked = await showPickSheet(
        context,
        title: 'Équipement',
        selected: model.equipment,
        emptyMessage: 'Aucun équipement enregistré.',
        options: _equipmentOptions(refs),
      );
      if (picked != null) model.selectEquipment(picked);
    },
  ),
  const NewTextField(
    field: NewField.room,
    label: 'Pièce concernée',
    hint: 'Ex. Cellier',
    maxLength: 80,
  ),
  const NewTextField(
    field: NewField.due,
    label: 'Échéance',
    hint: 'JJ/MM/AAAA',
    maxLength: 10,
    keyboardType: TextInputType.datetime,
  ),
  NewPrioritySegments(
    selected: model.priority,
    onSelected: model.selectPriority,
  ),
];

/// Champs du type « Équipement ».
List<Widget> equipmentFields(
  BuildContext context,
  MaintenanceNewViewModel model,
  MaintenanceReferences refs,
) => [
  NewPickField(
    label: 'Propriété',
    required: true,
    value: model.property?.title,
    error: model.propertyError,
    onTap: () async {
      final picked = await showPickSheet(
        context,
        title: 'Propriété',
        selected: model.property,
        emptyMessage: 'Aucune propriété dans cette agence.',
        options: [
          for (final property in refs.properties)
            PickOption(
              value: property,
              label: property.name,
              sub: property.city,
            ),
        ],
      );
      if (picked != null) model.selectProperty(picked);
    },
  ),
  const NewTextField(
    field: NewField.name,
    label: 'Nom de l’équipement',
    hint: 'Ex. Chaudière',
    required: true,
  ),
  const NewTextField(
    field: NewField.brand,
    label: 'Marque',
    hint: 'Ex. Saunier Duval',
  ),
  const NewTextField(
    field: NewField.model,
    label: 'Modèle',
    hint: 'Ex. ThemaPlus F30',
  ),
  const NewTextField(
    field: NewField.serial,
    label: 'Numéro de série',
    hint: '',
  ),
  NewPickField(
    label: 'Catégorie',
    value: model.category?.label,
    onTap: () async {
      final picked = await showPickSheet(
        context,
        title: 'Catégorie',
        selected: model.category,
        options: [
          for (final category in EquipmentCategory.values)
            PickOption(value: category, label: category.label),
        ],
      );
      if (picked != null) model.selectCategory(picked);
    },
  ),
  const NewTextField(
    field: NewField.installed,
    label: 'Date d’installation',
    hint: 'JJ/MM/AAAA',
    maxLength: 10,
    keyboardType: TextInputType.datetime,
  ),
  const NewTextField(
    field: NewField.warranty,
    label: 'Fin de garantie',
    hint: 'JJ/MM/AAAA',
    maxLength: 10,
    keyboardType: TextInputType.datetime,
  ),
  const NewTextField(
    field: NewField.notes,
    label: 'Notes',
    hint: 'Informations supplémentaires…',
    area: true,
    maxLength: 1000,
  ),
];

/// Champs du type « Plan », priorité et checklist comprises.
List<Widget> planFields(
  BuildContext context,
  MaintenanceNewViewModel model,
  MaintenanceReferences refs,
) => [
  NewPickField(
    label: 'Équipement',
    required: true,
    value: model.equipment?.name,
    error: model.equipmentError,
    onTap: () async {
      final picked = await showPickSheet(
        context,
        title: 'Équipement',
        selected: model.equipment,
        emptyMessage: 'Aucun équipement enregistré.',
        options: _equipmentOptions(refs),
      );
      if (picked != null) model.selectEquipment(picked);
    },
  ),
  const NewTextField(
    field: NewField.title,
    label: 'Titre du plan',
    hint: 'Ex. Contrôle de la VMC',
    required: true,
  ),
  const NewTextField(
    field: NewField.description,
    label: 'Description',
    hint: 'Description du plan de maintenance…',
    area: true,
    maxLength: 1000,
  ),
  NewPickField(
    label: 'Fréquence',
    value: model.frequency?.label,
    onTap: () async {
      final picked = await showPickSheet(
        context,
        title: 'Fréquence',
        selected: model.frequency,
        options: [
          for (final frequency in PlanFrequency.values)
            PickOption(value: frequency, label: frequency.label),
        ],
      );
      if (picked != null) model.selectFrequency(picked);
    },
  ),
  const NewTextField(
    field: NewField.minutes,
    label: 'Durée estimée (minutes)',
    hint: 'Ex. 60',
    maxLength: 4,
    keyboardType: TextInputType.number,
  ),
  NewPickField(
    label: 'Assigner à',
    value: model.assignee?.name,
    onTap: () async {
      final picked = await showPickSheet(
        context,
        title: 'Assigné à',
        selected: model.assignee,
        emptyMessage: 'Aucun membre disponible.',
        options: [
          for (final member in refs.members)
            PickOption(value: member, label: member.name),
        ],
      );
      if (picked != null) model.selectAssignee(picked);
    },
  ),
  NewPrioritySegments(
    selected: model.priority,
    onSelected: model.selectPriority,
  ),
  NewChecklistField(
    items: model.checklist,
    onDraft: model.setChecklistDraft,
    onAdd: model.addChecklistItem,
    onRemove: model.removeChecklistItem,
  ),
];

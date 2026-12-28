import 'package:flutter/material.dart';

import '../../forms/select_field.dart';
import '../../shared/planche/planche.dart';
import '../models/planning_lookups.dart';
import 'planche_pickers.dart';

/// Sections du formulaire de tâche : informations, planification,
/// responsable et rattachement, comme la planche 134.
class const TaskFormSections({
  super.key,
  required final TextEditingController title,
  required final DateTime? due,
  required final ValueChanged<DateTime?> onDue,
  required final TextEditingController remind,
  required final String? titleError,
  required final bool dueInvalid,
  required final bool remindInvalid,
  required final String? serverError,
  required final PlanningLookups lookups,
  required final String? assignee,
  required final String? propertyId,
  required final VoidCallback onChanged,
  required final ValueChanged<String?> onAssignee,
  required final ValueChanged<String?> onProperty,
}) extends StatelessWidget {
  static const titleLimit = 120;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        const PlancheSectionHeader(title: 'Informations'),
        PlancheFieldGroup(
          children: [
            PlancheField(
              label: 'Titre',
              required: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PlancheTextInput(
                    controller: title,
                    hint: 'Ex. Relever les compteurs d’eau',
                    invalid: titleError != null,
                    maxLength: titleLimit,
                    semanticLabel: 'Titre',
                    onChanged: (_) => onChanged(),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(titleError ?? '', style: PlancheText.error),
                      ),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${title.text.characters.length} / $titleLimit',
                            style: PlancheText.t3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const PlancheSectionHeader(title: 'Planification'),
        PlancheFieldGroup(
          children: [
            PlancheDateField(
              label: 'Échéance',
              required: true,
              value: due,
              onChanged: onDue,
            ),
            PlancheField(
              label: 'Rappel (jours avant)',
              child: PlancheTextInput(
                controller: remind,
                hint: 'Ex. 2',
                invalid: remindInvalid,
                keyboardType: TextInputType.number,
                semanticLabel: 'Rappel en jours avant l’échéance',
                onChanged: (_) => onChanged(),
              ),
            ),
            if (dueInvalid) const _FieldError('Choisissez une échéance.'),
            if (remindInvalid)
              const _FieldError(
                'Le rappel est un nombre entier de jours entre 0 et 90.',
              ),
            if (serverError != null) _FieldError(serverError!),
          ],
        ),
        const PlancheSectionHeader(title: 'Responsable et rattachement'),
        PlancheFieldGroup(
          children: [
            PlancheChoiceField<String?>(
              label: 'Responsable',
              searchFrom: 1,
              value: assignee,
              onSelected: onAssignee,
              options: [
                const SelectOption(value: null, label: 'Non assignée'),
                for (final member in lookups.assignable)
                  SelectOption(
                    value: member.userId,
                    label: member.isSelf ? 'Moi (${member.name})' : member.name,
                  ),
              ],
            ),
            PlancheChoiceField<String?>(
              label: 'Bien',
              searchFrom: 1,
              value: propertyId,
              onSelected: onProperty,
              options: [
                const SelectOption(value: null, label: 'Aucun bien'),
                for (final property in lookups.properties)
                  SelectOption(value: property.id, label: property.name),
              ],
            ),
          ],
        ),
        const PlancheNote(
          text: 'Le bail et l’unité se rattachent depuis la fiche du bien concerné.',
        ),
      ],
    );
  }
}

class const _FieldError(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: PlancheText.error),
  );
}

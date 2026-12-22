import 'package:flutter/material.dart';

import '../../ui/ag_form.dart';
import '../../ui/ag_style.dart';
import '../models/wizard_form.dart';
import '../viewmodels/property_wizard_viewmodel.dart';
import 'lot_controls.dart';

class const WizardRoomsStep({
  super.key,
  required final PropertyWizardViewModel wizard,
  required final Map<String, String> errors,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final form = wizard.form;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        AgFormGroup(
          children: [
            if (form.kind.hasRooms) ...[
              _CounterRow(
                label: 'Pièces',
                value: form.rooms,
                onChanged: (value) {
                  form.rooms = value;
                  wizard.changed();
                },
              ),
              _CounterRow(
                label: 'Chambres',
                value: form.bedrooms,
                onChanged: (value) {
                  form.bedrooms = value;
                  wizard.changed();
                },
              ),
              _CounterRow(
                label: 'Salles de bain',
                value: form.bathrooms,
                onChanged: (value) {
                  form.bathrooms = value;
                  wizard.changed();
                },
              ),
            ],
            _CounterRow(
              label: 'Capacité d’accueil',
              value: form.capacity,
              onChanged: (value) {
                form.capacity = value;
                wizard.edited('capacity');
              },
            ),
            if (errors['capacity'] case final message?)
              AgFieldError(message: message),
            if (form.kind.hasFloor)
              _CounterRow(
                label: 'Étage',
                value: form.floor,
                min: WizardForm.floorMin,
                max: WizardForm.floorMax,
                onChanged: (value) {
                  form.floor = value;
                  wizard.edited('floor');
                },
              ),
            if (errors['floor'] case final message?)
              AgFieldError(message: message),
          ],
        ),
        if (form.capacity == 0)
          const AgInfoBanner(
            text:
                'Indiquez la capacité d’accueil : elle est demandée pour '
                'publier l’annonce.',
          ),
      ],
    );
  }
}

class const _CounterRow({
  required final String label,
  required final int value,
  required final ValueChanged<int> onChanged,
  final int min = 0,
  final int max = WizardForm.counterMax,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 56),
    child: Row(
      spacing: 8,
      children: [
        Expanded(child: Text(label, style: AgText.of(14, 20))),
        LotCounter(
          value: value,
          minusLabel: 'Retirer : $label',
          plusLabel: 'Ajouter : $label',
          onMinus: value > min ? () => onChanged(value - 1) : null,
          onPlus: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    ),
  );
}

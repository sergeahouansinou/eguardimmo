import 'package:flutter/material.dart';

import '../../ui/ag_controls.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_style.dart';
import '../../visits/listings/models/listing_draft.dart';
import '../../visits/listings/models/listing_enums.dart';
import '../viewmodels/property_wizard_viewmodel.dart';
import 'lot_controls.dart';
import 'wizard_input.dart';

class const WizardExtrasStep({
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
            for (final amenity in Amenity.values)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(amenity.label, style: AgText.of(14, 20)),
                    ),
                    LotSwitch(
                      value: form.amenities.contains(amenity),
                      label: amenity.label,
                      onChanged: (on) {
                        on
                            ? form.amenities.add(amenity)
                            : form.amenities.remove(amenity);
                        wizard.changed();
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
        AgFormGroup(
          children: [
            WizardInput(
              label: 'Description',
              hint: 'Décrivez le bien, le quartier, les conditions…',
              initial: form.description,
              error: errors['description'],
              maxLines: 6,
              onChanged: (value) {
                form.description = value;
                wizard.edited('description');
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${form.description.length} / ${ListingDraft.descriptionMax}',
                  style: AgText.tiny,
                ),
              ),
            ),
          ],
        ),
        AgFieldBlock(
          label: 'Politique d’annulation',
          child: AgSegments<CancellationPolicy>(
            label: 'Politique d’annulation',
            options: [
              for (final policy in CancellationPolicy.values)
                (policy, policy.label),
            ],
            selected: form.cancellation,
            onSelected: (policy) {
              form.cancellation = policy;
              wizard.changed();
            },
          ),
        ),
        Text(form.cancellation.hint, style: AgText.tiny),
      ],
    );
  }
}

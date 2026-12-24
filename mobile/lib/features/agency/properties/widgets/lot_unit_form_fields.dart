import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ui/ag_form.dart';
import '../models/unit_characteristics.dart';
import '../models/unit_form_input.dart';
import '../viewmodels/unit_form_state.dart';
import '../viewmodels/unit_form_viewmodel.dart';
import 'lot_form_options.dart';
import 'lot_form_parts.dart';
import 'lot_icons.dart';

/// Type de lot, référence, étage, superficie, numéro de place et annexe : le
/// bloc commun aux deux modes du formulaire.
class const LotUnitFormInfo({
  super.key,
  required final UnitFormState form,
  required final UnitFormViewModel model,
  required final UnitFormProblems problems,
  required final VoidCallback onPickType,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final edition = form.edition;
    final errors = model.errors;
    final split = MediaQuery.textScalerOf(context).scale(26);
    final referenceError = model.referenceTaken
        ? (edition
              ? 'Cette référence est déjà utilisée par un autre lot.'
              : 'Une autre unité de ce site porte déjà cette référence.')
        : problems.reference ?? errors.of(UnitFormViewModel.referenceKey);
    final floorError = problems.floor ?? errors.of('floor');
    final surfaceError = problems.surface ?? errors.of('surface_hundredths');
    return AgFormGroup(
      children: [
        if (edition)
          AgFieldBlock(
            label: 'Type de lot',
            required: true,
            error: errors.of('unit_type_term_id'),
            child: AgSelectValue(
              text: form.typeLabel ?? 'Choisir le type',
              placeholder: form.typeLabel == null,
              onTap: onPickType,
            ),
          ),
        AgFieldRow(
          label: 'Référence',
          required: true,
          error: referenceError,
          child: AgInlineInput(
            controller: form.reference,
            hint: edition ? 'Ex : APT-A1' : 'Ex : A-12',
            semanticLabel: 'Référence',
            invalid: referenceError != null,
            inputFormatters: edition
                ? null
                : [
                    LengthLimitingTextInputFormatter(
                      UnitFormInput.referenceLimit,
                    ),
                  ],
            onChanged: (_) => form.touch(),
          ),
        ),
        if (form.more)
          AgSplitFields(
            left: AgSplitField(
              label: 'Étage',
              child: AgInlineInput(
                controller: form.floor,
                hint: 'Ex : 2',
                semanticLabel: 'Étage',
                height: split,
                invalid: floorError != null,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                ),
                onChanged: (_) => form.touch(),
              ),
            ),
            right: AgSplitField(
              label: 'Superficie (m²)',
              child: AgInlineInput(
                controller: form.surface,
                hint: edition ? 'Ex : 25,5' : '0,00',
                semanticLabel: 'Superficie (m²)',
                height: split,
                invalid: surfaceError != null,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => form.touch(),
              ),
            ),
          ),
        if (floorError != null) AgFieldError(message: floorError),
        if (surfaceError != null) AgFieldError(message: surfaceError),
        if (!edition && form.more && form.sense == UnitSense.parking)
          AgFieldRow(
            label: 'Numéro de place',
            child: AgInlineInput(
              controller: form.spot,
              hint: 'Ex : 07',
              semanticLabel: 'Numéro de place',
              inputFormatters: [LengthLimitingTextInputFormatter(20)],
            ),
          ),
        if (edition)
          LotSwitchRow(
            icon: LotIcons.link,
            label: 'Annexe d’un autre lot',
            hint: 'Parking, cave ou garage rattaché',
            value: form.annex,
            onChanged: form.setAnnex,
          ),
      ],
    );
  }
}

class const LotParentBlock({
  super.key,
  required final String? label,
  required final String? error,
  required final VoidCallback? onTap,
  final String? note,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AgFormGroup(
    children: [
      AgFieldBlock(
        label: 'Unité de rattachement',
        required: true,
        error: error,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgSelectValue(
              text: label ?? 'Choisir l’unité',
              placeholder: label == null,
              onTap: onTap,
            ),
            if (note != null) LotNote(note!),
          ],
        ),
      ),
    ],
  );
}

class const LotCompositionFields({
  super.key,
  required final Map<String, TextEditingController> counts,
  required final String? error,
  required final VoidCallback onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.textScalerOf(context).scale(26);
    Widget field(String key, String label, String hint) => AgSplitField(
      label: label,
      child: AgInlineInput(
        controller: counts[key],
        hint: hint,
        semanticLabel: label,
        height: height,
        invalid: error != null,
        keyboardType: TextInputType.number,
        onChanged: (_) => onChanged(),
      ),
    );
    return AgFormGroup(
      children: [
        AgSplitFields(
          left: field('rooms', 'Pièces', '0'),
          right: field('bedrooms', 'Chambres', '0'),
        ),
        AgSplitFields(
          left: field('bathrooms', 'Salles de bain', '0'),
          right: field(
            'construction_year',
            'Année de construction',
            'Ex : 1998',
          ),
        ),
        if (error != null) AgFieldError(message: error!),
      ],
    );
  }
}

/// Compteurs et interrupteurs de la modification, selon le type du lot.
class const LotEditCharacteristics({
  super.key,
  required final UnitFormState form,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final sense = form.sense;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        LotFormTitle(LotFlags.title(sense)),
        AgFormGroup(
          children: [
            if (sense == UnitSense.residential)
              for (final key in const ['rooms', 'bedrooms', 'bathrooms'])
                LotCounterRow(
                  label: UnitFormState.countLabels[key]!,
                  value: UnitFormInput.integer(form.counts[key]!.text) ?? 0,
                  onMinus: () => form.step(key, -1),
                  onPlus: () => form.step(key, 1),
                ),
            for (final flag in LotFlags.of(sense))
              LotSwitchRow(
                label: flag.editLabel,
                value: form.flags[flag.key] ?? false,
                onChanged: (value) => form.setFlag(flag.key, value),
              ),
          ],
        ),
        if (form.overflow case final message?) LotNote(message, error: true),
        const LotNote(
          'Le loyer et les charges se définissent dans le bail (composantes du loyer) : le lot ne porte aucun montant.',
        ),
      ],
    );
  }
}

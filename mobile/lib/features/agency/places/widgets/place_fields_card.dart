import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../forms/field_errors.dart';
import '../../properties/models/property.dart';
import '../../ui/ag_controls.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../models/place_models.dart';
import '../viewmodels/place_form_controller.dart';
import 'place_country_sheet.dart';

class const PlaceFieldsCard({
  super.key,
  required final PlaceFormController controller,
  required final FieldErrors errors,
  final bool withType = true,
}) extends StatelessWidget {
  static const nameLimit = 200;

  Future<void> _pickCountry(BuildContext context) async {
    final picked = await showPlaceCountrySheet(
      context,
      selected: controller.country,
    );
    if (picked != null) controller.setCountry(picked);
  }

  @override
  Widget build(BuildContext context) {
    final shown = controller.shownProblems;
    String? error(String problemKey, String serverKey) =>
        shown[problemKey] ?? errors.of(serverKey);
    final nameError = error('name', 'name');
    final lineError = error('address.line1', 'address.line1');
    final postalError = error('address.postal_code', 'address.postal_code');
    final cityError = error('address.city', 'address.city');
    final splitHeight = MediaQuery.textScalerOf(context).scale(26);
    return AgFormGroup(
      children: [
        AgFieldRow(
          label: 'Nom de la place',
          required: true,
          error: nameError,
          child: AgInlineInput(
            controller: controller.name,
            hint: 'Ex : Résidence Les Palmiers',
            semanticLabel: 'Nom de la place',
            invalid: nameError != null,
            inputFormatters: [LengthLimitingTextInputFormatter(nameLimit)],
            textInputAction: TextInputAction.next,
          ),
        ),
        if (withType)
          AgFieldBlock(
            label: 'Type de site',
            required: true,
            error: errors.of('type'),
            child: AgSegments<PropertyType>(
              label: 'Type de site',
              options: [
                for (final type in PropertyType.values) (type, type.siteLabel),
              ],
              selected: controller.type,
              onSelected: controller.setType,
            ),
          ),
        AgFieldRow(
          label: 'Rue',
          required: true,
          error: lineError,
          child: AgInlineInput(
            controller: controller.line1,
            hint: 'Ex : 12 rue de Bellevue',
            semanticLabel: 'Rue',
            invalid: lineError != null,
            inputFormatters: [LengthLimitingTextInputFormatter(nameLimit)],
            textInputAction: TextInputAction.next,
          ),
        ),
        AgFieldRow(
          label: 'Complément d’adresse',
          error: errors.of('address.line2'),
          child: AgInlineInput(
            controller: controller.line2,
            hint: 'Bâtiment, étage, lieu-dit…',
            semanticLabel: 'Complément d’adresse',
            inputFormatters: [LengthLimitingTextInputFormatter(nameLimit)],
            textInputAction: TextInputAction.next,
          ),
        ),
        AgSplitFields(
          left: AgSplitField(
            label: 'Code postal',
            required: controller.draft.postalRequired,
            child: AgInlineInput(
              controller: controller.postalCode,
              hint: '94470',
              semanticLabel: 'Code postal',
              height: splitHeight,
              invalid: postalError != null,
              keyboardType: TextInputType.text,
              inputFormatters: [LengthLimitingTextInputFormatter(20)],
              textInputAction: TextInputAction.next,
            ),
          ),
          right: AgSplitField(
            label: 'Ville',
            required: true,
            child: AgInlineInput(
              controller: controller.city,
              hint: 'Boissy-Saint-Léger',
              semanticLabel: 'Ville',
              height: splitHeight,
              invalid: cityError != null,
              inputFormatters: [LengthLimitingTextInputFormatter(100)],
            ),
          ),
        ),
        if (postalError != null) AgFieldError(message: postalError),
        if (cityError != null) AgFieldError(message: cityError),
        AgFieldBlock(
          label: 'Pays',
          required: true,
          error: errors.of('address.country'),
          child: AgSelectValue(
            text: countryLabel(controller.country),
            icon: AgIcons.flag,
            onTap: () => _pickCountry(context),
          ),
        ),
      ],
    );
  }
}

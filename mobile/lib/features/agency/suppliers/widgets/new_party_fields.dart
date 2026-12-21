import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../models/supplier_party.dart';
import 'party_draft.dart';

class const NewPartyFields({
  super.key,
  required final PartyDraft draft,
  required final Map<String, List<String>> serverErrors,
  required final ValueChanged<PartyKind> onKind,
}) extends StatelessWidget {
  String? _server(List<String> keys) {
    for (final key in keys) {
      final message = serverErrors[key]?.firstOrNull;
      if (message != null) return message;
    }
    return null;
  }

  String? Function(String?) _check(
    String? Function(String?) local,
    List<String> keys,
  ) =>
      (value) => local(value) ?? _server(keys);

  @override
  Widget build(BuildContext context) {
    final company = draft.kind == PartyKind.company;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        ChoiceWrap(
          children: [
            for (final kind in PartyKind.values)
              AppChoiceChip(
                label: kind.label,
                selected: kind == draft.kind,
                onSelected: () => onKind(kind),
              ),
          ],
        ),
        if (company)
          AppTextField(
            label: 'Nom de la société',
            placeholder: 'Ex. : Plomberie Martin',
            controller: draft.companyName,
            validator: _check(draft.validateCompany, ['company_name']),
          )
        else ...[
          AppTextField(
            label: 'Nom',
            placeholder: 'Ex. : Martin',
            controller: draft.lastName,
            validator: _check(draft.validateLastName, ['last_name']),
          ),
          AppTextField(
            label: 'Prénom (facultatif)',
            placeholder: 'Ex. : Paul',
            controller: draft.firstName,
            validator: _check((_) => null, ['first_name']),
          ),
        ],
        AppTextField(
          label: 'E-mail (facultatif)',
          placeholder: 'contact@exemple.fr',
          controller: draft.email,
          keyboardType: TextInputType.emailAddress,
          validator: _check(draft.validateEmail, [
            draft.emailKey,
            'contact_points',
          ]),
        ),
        AppTextField(
          label: 'Téléphone (facultatif)',
          placeholder: 'Ex. : +33 6 12 34 56 78',
          controller: draft.phone,
          keyboardType: TextInputType.phone,
          validator: _check(draft.validatePhone, [draft.phoneKey]),
        ),
        AppTextField(
          label: 'Adresse (facultatif)',
          placeholder: 'Numéro et rue',
          controller: draft.line1,
          validator: _check(draft.validateLine1, ['address.line1', 'address']),
        ),
        AppTextField(
          label: 'Code postal',
          placeholder: 'Ex. : 69000',
          controller: draft.postalCode,
          validator: _check((_) => null, ['address.postal_code']),
        ),
        AppTextField(
          label: 'Ville',
          placeholder: 'Ex. : Lyon',
          controller: draft.city,
          validator: _check(draft.validateCity, ['address.city']),
        ),
        AppTextField(
          label: 'Pays (code à 2 lettres)',
          placeholder: 'Ex. : FR',
          controller: draft.country,
          maxLength: 2,
          validator: _check(draft.validateCountry, ['address.country']),
        ),
      ],
    );
  }
}

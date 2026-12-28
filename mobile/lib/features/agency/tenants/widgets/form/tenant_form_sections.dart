import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../kit/kit_controls.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/tenant_form_values.dart';
import '../../models/tenant_party.dart';
import 'tenant_day_field.dart';
import 'tenant_form_model.dart';

class const _GroupError({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: KitText.error),
  );
}

class const TenantIdentitySection({
  super.key,
  required final TenantFormModel model,
  required final bool editing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final errors = model.errors;
    final company = model.kind == PartyKind.company;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitSection(title: 'Identité'),
        const SizedBox(height: 12),
        KitFieldGroup(
          children: [
            if (company) ...[
              KitFieldRow(
                label: 'Raison sociale',
                required: true,
                error: errors[TenantField.name],
                child: KitTextField(
                  controller: model.company,
                  hint: 'Ex. COSYNIGHT SAS',
                  semanticLabel: 'Raison sociale',
                  invalid: errors.containsKey(TenantField.name),
                  capitalization: TextCapitalization.words,
                ),
              ),
              KitFieldRow(
                label: 'Siren',
                error: errors[TenantField.siren],
                child: KitTextField(
                  controller: model.siren,
                  hint: '9 chiffres',
                  semanticLabel: 'Siren',
                  invalid: errors.containsKey(TenantField.siren),
                  keyboardType: TextInputType.number,
                ),
              ),
            ] else ...[
              KitFieldPair(
                leftLabel: 'Prénom',
                left: KitTextField(
                  controller: model.firstName,
                  hint: 'Prénom du locataire',
                  semanticLabel: 'Prénom',
                  capitalization: TextCapitalization.words,
                ),
                rightLabel: 'Nom',
                rightRequired: true,
                rightError: errors[TenantField.name],
                right: KitTextField(
                  controller: model.lastName,
                  hint: 'Nom du locataire',
                  semanticLabel: 'Nom',
                  invalid: errors.containsKey(TenantField.name),
                  capitalization: TextCapitalization.words,
                ),
              ),
              KitFieldRow(
                label: 'Date de naissance',
                error: errors[TenantField.birth],
                child: TenantDayField(
                  label: 'Date de naissance',
                  controller: model.birth,
                  invalid: errors.containsKey(TenantField.birth),
                  firstDate: DateTime(1900),
                  lastDate: DateUtils.addDaysToDate(DateTime.now(), -1),
                  initialDate: DateTime(1990),
                  clearable: true,
                  onChanged: () => model.change(() {}),
                ),
              ),
              if (editing)
                KitFieldRow(
                  label: 'Profession',
                  child: KitTextField(
                    controller: model.profession,
                    hint: 'Ex. Ingénieur',
                    semanticLabel: 'Profession',
                    capitalization: TextCapitalization.sentences,
                  ),
                ),
            ],
            KitFieldColumn(
              label: 'Langue des documents',
              child: KitSegments<TenantLanguage>(
                label: 'Langue des documents',
                options: [
                  for (final language in TenantLanguage.values)
                    (language, language.label),
                ],
                selected: model.language,
                onSelected: (value) =>
                    model.change(() => model.language = value),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class const TenantContactSection({
  super.key,
  required final TenantFormModel model,
  required final bool editing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final errors = model.errors;
    final showAddress = editing || model.details;
    final addressInvalid = errors.containsKey(TenantField.address);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitSection(title: 'Contact'),
        const SizedBox(height: 12),
        KitFieldGroup(
          children: [
            KitFieldRow(
              label: 'E-mail',
              error: errors[TenantField.email],
              child: KitTextField(
                controller: model.email,
                hint: 'email@exemple.fr',
                semanticLabel: 'E-mail',
                invalid: errors.containsKey(TenantField.email),
                keyboardType: TextInputType.emailAddress,
              ),
            ),
            KitFieldRow(
              label: 'Téléphone',
              error: errors[TenantField.phone],
              child: KitTextField(
                controller: model.phone,
                hint: '06 12 34 56 78',
                semanticLabel: 'Téléphone',
                invalid: errors.containsKey(TenantField.phone),
                keyboardType: TextInputType.phone,
              ),
            ),
            if (errors[TenantField.contact] case final text?)
              _GroupError(text: text),
            if (showAddress)
              KitFieldRow(
                label: 'Adresse',
                child: KitTextField(
                  controller: model.line1,
                  hint: 'Numéro et rue',
                  semanticLabel: 'Adresse',
                  invalid: addressInvalid,
                  capitalization: TextCapitalization.sentences,
                ),
              ),
            if (editing)
              KitFieldPair(
                leftLabel: 'Code postal',
                left: KitTextField(
                  controller: model.postalCode,
                  hint: 'Code postal',
                  semanticLabel: 'Code postal',
                  invalid: addressInvalid,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                rightLabel: 'Ville',
                right: KitTextField(
                  controller: model.city,
                  hint: 'Ville',
                  semanticLabel: 'Ville',
                  invalid: addressInvalid,
                  capitalization: TextCapitalization.words,
                ),
              ),
            if (errors[TenantField.address] case final text?)
              if (showAddress) _GroupError(text: text),
          ],
        ),
        if (!editing && model.details) ...[
          const SizedBox(height: 10),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: KitInput(
                  controller: model.postalCode,
                  hint: 'Code postal',
                  invalid: addressInvalid,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              Expanded(
                child: KitInput(
                  controller: model.city,
                  hint: 'Ville',
                  invalid: addressInvalid,
                  capitalization: TextCapitalization.words,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class const TenantSchemeChoice({
  super.key,
  required final TenantFormModel model,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitSegments<IdentifierScheme>(
    label: 'Type de pièce d’identité',
    options: const [
      (IdentifierScheme.nationalId, 'Carte d’identité'),
      (IdentifierScheme.passport, 'Passeport'),
      (IdentifierScheme.residencePermit, 'Titre de séjour'),
    ],
    selected: model.scheme,
    onSelected: (value) => model.change(() => model.scheme = value),
  );
}

class const TenantIdNumberField({
  super.key,
  required final TenantFormModel model,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitFieldGroup(
    children: [
      KitFieldRow(
        label: 'Numéro',
        child: KitTextField(
          controller: model.idNumber,
          hint: 'Numéro de la pièce',
          semanticLabel: 'Numéro de la pièce',
          capitalization: TextCapitalization.characters,
        ),
      ),
    ],
  );
}

class const TenantMoreLink({super.key, required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ajouter des détails · 4 champs facultatifs',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          spacing: 8,
          children: [
            Icon(KitIcons.plusCircle, size: 18, color: KitColors.accentDark),
            Expanded(
              child: Text(
                'Ajouter des détails · 4 champs facultatifs',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: KitColors.accentDark,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class const TenantKindSwitch({super.key, required final TenantFormModel model})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitSegments<PartyKind>(
    label: 'Type de locataire',
    options: [for (final kind in PartyKind.values) (kind, kind.label)],
    selected: model.kind,
    onSelected: model.setKind,
  );
}

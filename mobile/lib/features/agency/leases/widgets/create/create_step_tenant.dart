import 'package:flutter/material.dart';

import '../../../../../core/utils/initials.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_rows.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../../shared/lookup_models.dart';
import '../../viewmodels/lease_create_viewmodel.dart';
import 'create_atoms.dart';

class const CreateStepTenant({
  super.key,
  required final LeaseCreateViewModel viewModel,
  required final bool invalidTenant,
  required final VoidCallback onPickTenant,
  required final VoidCallback onNewTenant,
  required final VoidCallback onAddCoTenant,
  required final VoidCallback onPickGuarantor,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final form = viewModel.form;
    final tenant = form.tenant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitSection(title: 'Locataire principal'),
        const SizedBox(height: 8),
        KitFieldGroup(
          children: [
            CreatePickRow(
              placeholder: 'Choisir un locataire',
              semanticLabel: 'Locataire',
              value: tenant?.name,
              subtitle: tenant?.email ?? tenant?.phone,
              invalid: invalidTenant && tenant == null,
              onTap: onPickTenant,
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: CreateLink(
            label: 'Nouveau locataire',
            icon: KitIcons.plus,
            onTap: onNewTenant,
          ),
        ),
        KitSection(
          title: 'Co-titulaires',
          trailing: CreateLink(
            label: 'Ajouter',
            semanticLabel: 'Ajouter un co-titulaire',
            onTap: tenant == null ? null : onAddCoTenant,
            style: KitText.link.copyWith(fontSize: 13),
          ),
        ),
        const SizedBox(height: 8),
        if (form.coTenants.isEmpty)
          const Text(
            'Aucun co-titulaire. Les quittances restent au nom du locataire principal.',
            style: KitText.sub,
          )
        else
          KitRegister(
            children: [
              for (final person in form.coTenants)
                _CoTenantRow(
                  person: person,
                  onRemove: () => viewModel.edit(
                    (f) => f.coTenants = [
                      for (final other in f.coTenants)
                        if (other.id != person.id) other,
                    ],
                  ),
                ),
            ],
          ),
        if (form.details) ...[
          const KitSection(title: 'Garant (facultatif)'),
          const SizedBox(height: 8),
          KitFieldGroup(
            children: [
              CreatePickRow(
                placeholder: 'Prénom Nom',
                semanticLabel: 'Nom du garant',
                value: form.guarantor?.name,
                subtitle: form.guarantor?.email,
                onTap: onPickGuarantor,
              ),
              KitFieldRow(
                label: 'Plafond de garantie (€)',
                child: CreateTextField(
                  value: form.guaranteeLimit,
                  hint: 'Ex. 7 200',
                  semanticLabel: 'Plafond de garantie',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: CreateTextField.money,
                  onChanged: (v) => viewModel.edit((f) => f.guaranteeLimit = v),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class const _CoTenantRow({
  required final PartyOption person,
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 56),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        spacing: 10,
        children: [
          KitAvatar(initials: initialsOf(person.name), size: 32),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person.name, style: KitText.title),
                const Text(
                  'Solidairement responsable du loyer',
                  style: KitText.tiny,
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Retirer ${person.name}',
            excludeSemantics: true,
            child: InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(20),
              child: const SizedBox.square(
                dimension: 40,
                child: Icon(KitIcons.close, size: 18, color: KitColors.muted),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

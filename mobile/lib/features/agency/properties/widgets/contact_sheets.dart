import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../forms/select_field.dart';
import '../../shared/lookup_models.dart';
import '../../shared/lookup_service.dart';
import '../../shared/remote_picker.dart';
import '../models/catalog_models.dart';
import '../models/property_contact.dart';
import '../services/catalog_service.dart';
import '../viewmodels/property_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import 'create_party_sheet.dart';

enum ContactAction() {
  remove,
  openUnit,
}

Future<ContactAction?> showContactDetail(
  BuildContext context,
  PropertyContact contact, {
  required bool canWrite,
}) => showAppSheet<ContactAction>(
  context,
  builder: (sheet) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        contact.partyAnonymized ? 'Contact anonymisé' : contact.partyName,
        style: Theme.of(sheet).textTheme.titleLarge,
      ),
      const SizedBox(height: AppSpacing.md),
      KeyValueRow(
        label: 'Nature',
        value: contact.partyKind == 'company' ? 'Société' : 'Personne',
      ),
      KeyValueRow(
        label: 'Catégorie',
        value: contact.category?.label ?? 'Sans catégorie',
      ),
      KeyValueRow(label: 'Rattaché à', value: contact.scope),
      KeyValueRow(
        label: 'Ajouté le',
        value: Formatters.dateLong(contact.createdAt.toLocal()),
      ),
      const SizedBox(height: AppSpacing.lg),
      if (contact.unitId != null) ...[
        AppButton(
          label: 'Ouvrir le lot ${contact.unitReference ?? ''}'.trim(),
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: () => Navigator.of(sheet).pop(ContactAction.openUnit),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      if (canWrite)
        AppButton(
          label: 'Retirer ce contact du bien',
          style: AppButtonStyle.dangerOutline,
          expanded: true,
          onPressed: () => Navigator.of(sheet).pop(ContactAction.remove),
        ),
    ],
  ),
);

Future<void> showAddContactSheet(
  BuildContext context, {
  required PropertyContactsViewModel contacts,
  required LookupService lookup,
  required CatalogService catalog,
  required String organization,
  required String propertyId,
}) => showAppSheet<void>(
  context,
  builder: (sheet) => _AddContactSheet(
    contacts: contacts,
    lookup: lookup,
    catalog: catalog,
    organization: organization,
    propertyId: propertyId,
  ),
);

class const _AddContactSheet({
  required final PropertyContactsViewModel contacts,
  required final LookupService lookup,
  required final CatalogService catalog,
  required final String organization,
  required final String propertyId,
}) extends StatefulWidget {
  @override
  State<_AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState() extends State<_AddContactSheet> {
  late final Future<List<CatalogTerm>> _categories = widget.catalog.terms(
    widget.organization,
    'contact_category',
  );
  SelectOption<PartyOption>? _party;
  SelectOption<UnitOption>? _unit;
  String? _categoryId;
  String? _partyError;
  String? _error;

  Future<void> _submit() async {
    final party = _party;
    if (party == null) {
      setState(() => _partyError = 'Choisissez un contact.');
      return;
    }
    setState(() {
      _partyError = null;
      _error = null;
    });
    final outcome = await widget.contacts.add(
      partyId: party.value.id,
      unitId: _unit?.value.id,
      categoryId: _categoryId,
    );
    if (!mounted) return;
    switch (outcome) {
      case WriteSaved():
        Navigator.of(context).pop();
      case WriteRejected(:final message):
        setState(() => _error = message);
      case WriteSkipped():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FutureBuilder<List<CatalogTerm>>(
      future: _categories,
      builder: (context, snapshot) {
        final terms = snapshot.data;
        return FormSheet(
          title: 'Ajouter un contact',
          submitLabel: 'Ajouter',
          error:
              _error ??
              (snapshot.hasError
                  ? 'Catégories indisponibles. Fermez puis rouvrez cette feuille.'
                  : null),
          onSubmit: _submit,
          children: [
            RemotePickerField<PartyOption>(
              label: 'Contact',
              valueLabel: _party?.label,
              value: _party?.value,
              errorText: _partyError,
              createLabel: 'Nouveau contact',
              search: (query) async => [
                for (final party in await widget.lookup.parties(
                  widget.organization,
                  q: query,
                ))
                  SelectOption(
                    value: party,
                    label: party.name,
                    hint: party.contact,
                  ),
              ],
              onCreate: (context) => showCreatePartySheet(
                context,
                lookup: widget.lookup,
                organization: widget.organization,
              ),
              onChanged: (option) => setState(() => _party = option),
            ),
            if (terms == null && !snapshot.hasError)
              Text(
                'Chargement des catégories…',
                style: TextStyle(color: p.textMuted),
              )
            else
              SelectField<String>(
                label: 'Catégorie (facultatif)',
                placeholder: 'Aucune catégorie',
                clearable: true,
                value: _categoryId,
                options: [
                  for (final term in terms ?? const <CatalogTerm>[])
                    SelectOption(value: term.id, label: term.label),
                ],
                onChanged: (id) => setState(() => _categoryId = id),
              ),
            RemotePickerField<UnitOption>(
              label: 'Lot concerné (facultatif)',
              placeholder: 'Tout le bien',
              clearable: true,
              valueLabel: _unit?.value.reference,
              value: _unit?.value,
              search: (query) async => [
                for (final unit in await widget.lookup.units(
                  widget.organization,
                  q: query,
                  propertyId: widget.propertyId,
                ))
                  SelectOption(
                    value: unit,
                    label: unit.reference,
                    hint: unit.typeLabel,
                  ),
              ],
              onChanged: (option) => setState(() => _unit = option),
            ),
          ],
        );
      },
    );
  }
}

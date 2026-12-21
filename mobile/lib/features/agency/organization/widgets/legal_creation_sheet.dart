import 'package:flutter/material.dart';

import '../../../../core/widgets/field_sheet.dart';
import '../models/legal_identity.dart';
import 'legal_sheets.dart';
import 'legal_validators.dart';

Future<bool> showCreationSheet(
  BuildContext context, {
  required String country,
  required LegalSave save,
}) => showFieldSheet(
  context,
  title: 'Identité légale',
  intro: 'Le régime de TVA est réglé sur « Normal », sans TVA sur les débits. Vous pourrez le modifier ensuite.',
  fields: [
    const SheetField(
      key: 'legal_name',
      label: 'Raison sociale',
      placeholder: 'Agence du Port SARL',
      maxLength: 200,
      validator: LegalValidators.required,
    ),
    const SheetField(
      key: 'line1',
      serverKey: 'address.line1',
      label: 'Adresse',
      placeholder: '24 avenue de la République',
      maxLength: 200,
      validator: LegalValidators.required,
    ),
    const SheetField(
      key: 'postal_code',
      serverKey: 'address.postal_code',
      label: 'Code postal',
      placeholder: '75011',
      maxLength: 12,
      validator: LegalValidators.required,
    ),
    const SheetField(
      key: 'city',
      serverKey: 'address.city',
      label: 'Ville',
      placeholder: 'Paris',
      maxLength: 120,
      validator: LegalValidators.required,
    ),
    SheetField(
      key: 'country',
      serverKey: 'address.country',
      label: 'Pays (code à 2 lettres)',
      placeholder: 'FR',
      initial: country,
      maxLength: 2,
      validator: LegalValidators.country,
    ),
    const SheetField(
      key: 'siren',
      label: 'SIREN',
      placeholder: '912345678',
      keyboardType: TextInputType.number,
      maxLength: 9,
      validator: LegalValidators.siren,
    ),
  ],
  submit: (context, values) => save(
    context,
    LegalIdentity.initial(
      legalName: values['legal_name']!.trim(),
      address: LegalAddress(
        line1: values['line1']!.trim(),
        line2: null,
        postalCode: values['postal_code']!.trim(),
        city: values['city']!.trim(),
        country: values['country']!.trim().toUpperCase(),
      ),
      siren: values['siren']!.trim(),
    ),
  ),
);

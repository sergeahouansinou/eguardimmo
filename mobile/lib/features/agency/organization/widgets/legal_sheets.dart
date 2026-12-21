import 'package:flutter/material.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/field_sheet.dart';
import '../models/legal_identity.dart';
import '../models/minor_units.dart';
import 'legal_validators.dart';

typedef LegalSave = Future<GuardedOutcome> Function(
  BuildContext context,
  LegalIdentity next,
);

const _invalidAmount = GuardedRefused('Montant invalide.');

String _amountPlaceholder(String currency) =>
    Formatters.decimalsFor(currency) == 0 ? '1000000' : '10000,50';

String _amountInitial(int? amount, String currency) =>
    amount == null ? '' : MinorUnits.edit(amount, currency: currency);

Future<bool> showCompanySheet(
  BuildContext context, {
  required LegalIdentity current,
  required String currency,
  required LegalSave save,
}) => showFieldSheet(
  context,
  title: 'Société',
  fields: [
    SheetField(
      key: 'legal_name',
      label: 'Raison sociale',
      placeholder: 'Agence du Port SARL',
      initial: current.legalName,
      maxLength: 200,
      validator: LegalValidators.required,
    ),
    SheetField(
      key: 'legal_form',
      label: 'Forme juridique',
      placeholder: 'SAS, SARL, SCI',
      initial: current.legalForm ?? '',
      maxLength: 80,
    ),
    SheetField(
      key: 'siren',
      label: 'SIREN',
      placeholder: '912345678',
      initial: current.siren,
      keyboardType: TextInputType.number,
      maxLength: 9,
      validator: LegalValidators.siren,
    ),
    SheetField(
      key: 'siret',
      label: 'SIRET',
      placeholder: '91234567800012',
      initial: current.siret ?? '',
      keyboardType: TextInputType.number,
      maxLength: 14,
      validator: LegalValidators.siret,
    ),
    SheetField(
      key: 'registry_city',
      label: 'Ville du RCS',
      placeholder: 'Paris',
      initial: current.registryCity ?? '',
      maxLength: 120,
    ),
    SheetField(
      key: 'share_capital',
      label: 'Capital social ($currency)',
      placeholder: _amountPlaceholder(currency),
      initial: _amountInitial(current.shareCapital, currency),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: LegalValidators.amount(currency),
    ),
  ],
  submit: (context, values) {
    final capital = LegalValidators.amountOf(values['share_capital'], currency);
    if (capital == null &&
        LegalValidators.clean(values['share_capital']) != null) {
      return Future.value(_invalidAmount);
    }
    return save(
      context,
      current.withCompany(
        legalName: values['legal_name']!.trim(),
        legalForm: LegalValidators.clean(values['legal_form']),
        siren: values['siren']!.trim(),
        siret: LegalValidators.clean(values['siret']),
        registryCity: LegalValidators.clean(values['registry_city']),
        shareCapital: capital,
      ),
    );
  },
);

Future<bool> showAddressSheet(
  BuildContext context, {
  required LegalIdentity current,
  required LegalSave save,
}) {
  final address = current.address;
  return showFieldSheet(
    context,
    title: 'Adresse',
    fields: [
      SheetField(
        key: 'line1',
        serverKey: 'address.line1',
        label: 'Adresse',
        placeholder: '24 avenue de la République',
        initial: address.line1,
        maxLength: 200,
        validator: LegalValidators.required,
      ),
      SheetField(
        key: 'line2',
        serverKey: 'address.line2',
        label: 'Complément d’adresse',
        placeholder: 'Bâtiment B, 2e étage',
        initial: address.line2 ?? '',
        maxLength: 200,
      ),
      SheetField(
        key: 'postal_code',
        serverKey: 'address.postal_code',
        label: 'Code postal',
        placeholder: '75011',
        initial: address.postalCode,
        maxLength: 12,
        validator: LegalValidators.required,
      ),
      SheetField(
        key: 'city',
        serverKey: 'address.city',
        label: 'Ville',
        placeholder: 'Paris',
        initial: address.city,
        maxLength: 120,
        validator: LegalValidators.required,
      ),
      SheetField(
        key: 'country',
        serverKey: 'address.country',
        label: 'Pays (code à 2 lettres)',
        placeholder: 'FR',
        initial: address.country,
        maxLength: 2,
        validator: LegalValidators.country,
      ),
    ],
    submit: (context, values) => save(
      context,
      current.withAddress(
        LegalAddress(
          line1: values['line1']!.trim(),
          line2: LegalValidators.clean(values['line2']),
          postalCode: values['postal_code']!.trim(),
          city: values['city']!.trim(),
          country: values['country']!.trim().toUpperCase(),
        ),
      ),
    ),
  );
}

Future<bool> showContactSheet(
  BuildContext context, {
  required LegalIdentity current,
  required LegalSave save,
}) => showFieldSheet(
  context,
  title: 'Coordonnées',
  intro: 'Laissez un champ vide pour l’effacer.',
  fields: [
    SheetField(
      key: 'phone',
      label: 'Téléphone',
      placeholder: '+33 1 00 00 00 21',
      initial: current.phone ?? '',
      keyboardType: TextInputType.phone,
      maxLength: 32,
      validator: LegalValidators.phone,
    ),
    SheetField(
      key: 'contact_email',
      label: 'E-mail de contact',
      placeholder: 'contact@agence.fr',
      initial: current.contactEmail ?? '',
      keyboardType: TextInputType.emailAddress,
      maxLength: 120,
      validator: LegalValidators.email,
    ),
  ],
  submit: (context, values) => save(
    context,
    current.withContact(
      phone: LegalValidators.clean(values['phone']),
      contactEmail: LegalValidators.clean(values['contact_email']),
    ),
  ),
);

Future<bool> showVatNumberSheet(
  BuildContext context, {
  required LegalIdentity current,
  required LegalSave save,
}) => showFieldSheet(
  context,
  title: 'Numéro de TVA',
  intro: 'Laissez le champ vide pour l’effacer.',
  fields: [
    SheetField(
      key: 'vat_number',
      label: 'Numéro de TVA',
      placeholder: 'FR12345678901',
      initial: current.vatNumber ?? '',
      maxLength: 14,
      validator: LegalValidators.vatNumber,
    ),
  ],
  submit: (context, values) => save(
    context,
    current.withTax(
      vatNumber: LegalValidators.clean(values['vat_number'])?.toUpperCase(),
      vatRegime: current.vatRegime,
      vatOnDebits: current.vatOnDebits,
      paymentTermsDays: current.paymentTermsDays,
    ),
  ),
);

Future<bool> showPaymentTermsSheet(
  BuildContext context, {
  required LegalIdentity current,
  required LegalSave save,
}) => showFieldSheet(
  context,
  title: 'Délai de paiement',
  intro: 'Nombre de jours, de 0 à 120. Laissez vide pour l’effacer.',
  fields: [
    SheetField(
      key: 'payment_terms_days',
      label: 'Délai de paiement (jours)',
      placeholder: '30',
      initial: current.paymentTermsDays?.toString() ?? '',
      keyboardType: TextInputType.number,
      maxLength: 3,
      validator: LegalValidators.paymentTerms,
    ),
  ],
  submit: (context, values) => save(
    context,
    current.withTax(
      vatNumber: current.vatNumber,
      vatRegime: current.vatRegime,
      vatOnDebits: current.vatOnDebits,
      paymentTermsDays: int.tryParse(
        LegalValidators.clean(values['payment_terms_days']) ?? '',
      ),
    ),
  ),
);

Future<bool> showProfessionalSheet(
  BuildContext context, {
  required LegalIdentity current,
  required String currency,
  required LegalSave save,
}) => showFieldSheet(
  context,
  title: 'Carte professionnelle et garantie',
  intro: 'Laissez un champ vide pour l’effacer.',
  fields: [
    SheetField(
      key: 'professional_card_number',
      label: 'Numéro de carte professionnelle',
      placeholder: 'CPI 7501 2018 000 000 123',
      initial: current.professionalCardNumber ?? '',
      maxLength: 60,
    ),
    SheetField(
      key: 'professional_card_issuer',
      label: 'Carte délivrée par',
      placeholder: 'CCI Paris Île-de-France',
      initial: current.professionalCardIssuer ?? '',
      maxLength: 120,
    ),
    SheetField(
      key: 'guarantee_provider',
      label: 'Garant',
      placeholder: 'Galian assurances',
      initial: current.guaranteeProvider ?? '',
      maxLength: 160,
    ),
    SheetField(
      key: 'guarantee_amount',
      label: 'Montant de la garantie ($currency)',
      placeholder: _amountPlaceholder(currency),
      initial: _amountInitial(current.guaranteeAmount, currency),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: LegalValidators.amount(currency),
    ),
  ],
  submit: (context, values) {
    final amount = LegalValidators.amountOf(
      values['guarantee_amount'],
      currency,
    );
    if (amount == null &&
        LegalValidators.clean(values['guarantee_amount']) != null) {
      return Future.value(_invalidAmount);
    }
    return save(
      context,
      current.withProfessional(
        cardNumber: LegalValidators.clean(values['professional_card_number']),
        cardIssuer: LegalValidators.clean(values['professional_card_issuer']),
        guaranteeProvider: LegalValidators.clean(values['guarantee_provider']),
        guaranteeAmount: amount,
      ),
    );
  },
);

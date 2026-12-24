import 'package:flutter/material.dart';

import '../../../widgets/legal_validators.dart';

enum EditKey() {
  legal,
  form,
  siren,
  siret,
  tva,
  carte,
  adr,
  cp,
  ville,
  mail,
  tel,
  site,
  wa,
  fb,
  ig,
  li,
}

class const EditField({
  required final EditKey key,
  required final String label,
  required final String placeholder,
  final TextInputType keyboard = TextInputType.text,
  final bool required = false,
  final int maxLength = 200,
  final String? Function(String value)? validator,
  final String? serverKey,
  final bool saved = true,
}) {}

class const EditSection(final String title, final List<EditField> fields) {}

/// Validations de la planche 164 ; le serveur reste juge des formats.
abstract final class AgencyEditRules() {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _phone = RegExp(r'^\+?[0-9 ().-]{6,31}$');

  static bool _digits(String value, int count) =>
      RegExp('^[0-9]{$count}\$').hasMatch(value.replaceAll(RegExp(r'\s'), ''));

  static String? legalName(String value) =>
      value.trim().isEmpty ? 'La raison sociale est obligatoire.' : null;

  static String? siren(String value) =>
      _digits(value, 9) ? null : 'Le SIREN comporte 9 chiffres.';

  static String? siret(String value) =>
      value.trim().isEmpty || _digits(value, 14)
      ? null
      : 'Le SIRET comporte 14 chiffres.';

  static String? vat(String value) => LegalValidators.vatNumber(value);

  static String? address(String value) =>
      value.trim().isEmpty ? 'L’adresse est obligatoire.' : null;

  static String? postalCode(String value) =>
      value.trim().isEmpty ? 'Le code postal est obligatoire.' : null;

  static String? city(String value) =>
      value.trim().isEmpty ? 'La ville est obligatoire.' : null;

  static String? email(String value) => _email.hasMatch(value.trim())
      ? null
      : 'Saisissez une adresse e-mail valide.';

  static String? phone(String value) {
    final text = value.trim();
    final digits = text.replaceAll(RegExp(r'\D'), '').length;
    return digits >= 9 && _phone.hasMatch(text)
        ? null
        : 'Saisissez un numéro valide.';
  }

  static String? website(String value) =>
      value.trim().isEmpty || RegExp(r'^https?://').hasMatch(value.trim())
      ? null
      : 'L’adresse doit commencer par https://';
}

/// Champs de la planche 164. Site, WhatsApp et réseaux sociaux n'ont aucune
/// colonne côté serveur : [EditField.saved] faux.
abstract final class AgencyEditSpec() {
  static const sections = [
    EditSection('Identité légale', [
      EditField(
        key: EditKey.legal,
        label: 'Raison sociale',
        placeholder: 'ex : Agence du Port SAS',
        required: true,
        validator: AgencyEditRules.legalName,
        serverKey: 'legal_name',
      ),
      EditField(
        key: EditKey.form,
        label: 'Forme juridique',
        placeholder: 'Ex : SAS',
        maxLength: 80,
        serverKey: 'legal_form',
      ),
      EditField(
        key: EditKey.siren,
        label: 'SIREN',
        placeholder: '9 chiffres',
        keyboard: TextInputType.number,
        required: true,
        maxLength: 11,
        validator: AgencyEditRules.siren,
        serverKey: 'siren',
      ),
      EditField(
        key: EditKey.siret,
        label: 'SIRET',
        placeholder: '14 chiffres',
        keyboard: TextInputType.number,
        maxLength: 17,
        validator: AgencyEditRules.siret,
        serverKey: 'siret',
      ),
      EditField(
        key: EditKey.tva,
        label: 'N° de TVA intracommunautaire',
        placeholder: 'FR00000000000',
        maxLength: 14,
        validator: AgencyEditRules.vat,
        serverKey: 'vat_number',
      ),
      EditField(
        key: EditKey.carte,
        label: 'Carte professionnelle',
        placeholder: 'Numéro de carte',
        maxLength: 60,
        serverKey: 'professional_card_number',
      ),
    ]),
    EditSection('Siège', [
      EditField(
        key: EditKey.adr,
        label: 'Adresse',
        placeholder: 'ex : 12 rue du Général Leclerc',
        required: true,
        validator: AgencyEditRules.address,
        serverKey: 'address.line1',
      ),
      EditField(
        key: EditKey.cp,
        label: 'Code postal',
        placeholder: 'ex : 94450',
        keyboard: TextInputType.number,
        required: true,
        maxLength: 12,
        validator: AgencyEditRules.postalCode,
        serverKey: 'address.postal_code',
      ),
      EditField(
        key: EditKey.ville,
        label: 'Ville',
        placeholder: 'ex : Limeil-Brévannes',
        required: true,
        maxLength: 120,
        validator: AgencyEditRules.city,
        serverKey: 'address.city',
      ),
    ]),
    EditSection('Contact', [
      EditField(
        key: EditKey.mail,
        label: 'E-mail',
        placeholder: 'ex : contact@agence.fr',
        keyboard: TextInputType.emailAddress,
        required: true,
        maxLength: 120,
        validator: AgencyEditRules.email,
        serverKey: 'contact_email',
      ),
      EditField(
        key: EditKey.tel,
        label: 'Téléphone',
        placeholder: 'ex : 01 45 69 00 12',
        keyboard: TextInputType.phone,
        required: true,
        maxLength: 32,
        validator: AgencyEditRules.phone,
        serverKey: 'phone',
      ),
      EditField(
        key: EditKey.site,
        label: 'Site internet',
        placeholder: 'https://',
        keyboard: TextInputType.url,
        validator: AgencyEditRules.website,
        saved: false,
      ),
      EditField(
        key: EditKey.wa,
        label: 'WhatsApp',
        placeholder: 'N° WhatsApp',
        keyboard: TextInputType.phone,
        maxLength: 32,
        saved: false,
      ),
    ]),
    EditSection('Réseaux sociaux', [
      EditField(
        key: EditKey.fb,
        label: 'Facebook',
        placeholder: 'https://facebook.com/…',
        keyboard: TextInputType.url,
        saved: false,
      ),
      EditField(
        key: EditKey.ig,
        label: 'Instagram',
        placeholder: 'https://instagram.com/…',
        keyboard: TextInputType.url,
        saved: false,
      ),
      EditField(
        key: EditKey.li,
        label: 'LinkedIn',
        placeholder: 'https://linkedin.com/…',
        keyboard: TextInputType.url,
        saved: false,
      ),
    ]),
  ];

  static final Iterable<EditField> all = [
    for (final section in sections) ...section.fields,
  ];
}

import '../models/minor_units.dart';

/// Contrôles légers avant envoi : le serveur reste juge des formats.
abstract final class LegalValidators() {
  static final RegExp _siren = RegExp(r'^\d{9}$');
  static final RegExp _siret = RegExp(r'^\d{14}$');
  static final RegExp _vat = RegExp(r'^[A-Z]{2}[A-Z0-9]{2,12}$');
  static final RegExp _country = RegExp(r'^[A-Z]{2}$');
  static final RegExp _phone = RegExp(r'^\+?[0-9 ().-]{6,31}$');
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? clean(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static String? required(String? value) =>
      clean(value) == null ? 'Champ obligatoire.' : null;

  static String? siren(String? value) {
    final text = clean(value);
    if (text == null) return 'Champ obligatoire.';
    return _siren.hasMatch(text) ? null : 'Le SIREN compte 9 chiffres.';
  }

  static String? siret(String? value) {
    final text = clean(value);
    if (text == null) return null;
    return _siret.hasMatch(text) ? null : 'Le SIRET compte 14 chiffres.';
  }

  static String? vatNumber(String? value) {
    final text = clean(value)?.toUpperCase();
    if (text == null) return null;
    return _vat.hasMatch(text)
        ? null
        : 'Deux lettres de pays puis 2 à 12 caractères.';
  }

  static String? country(String? value) {
    final text = clean(value)?.toUpperCase();
    if (text == null) return 'Champ obligatoire.';
    return _country.hasMatch(text) ? null : 'Code à 2 lettres, par exemple FR.';
  }

  static String? phone(String? value) {
    final text = clean(value);
    if (text == null) return null;
    return _phone.hasMatch(text) ? null : 'Numéro de téléphone invalide.';
  }

  static String? email(String? value) {
    final text = clean(value);
    if (text == null) return null;
    return _email.hasMatch(text) ? null : 'Adresse e-mail invalide.';
  }

  static String? paymentTerms(String? value) {
    final text = clean(value);
    if (text == null) return null;
    final days = int.tryParse(text);
    return days != null && days >= 0 && days <= 120
        ? null
        : 'Un nombre de jours entre 0 et 120.';
  }

  static String? Function(String?) amount(String currency) => (value) {
    final text = clean(value);
    if (text == null) return null;
    return MinorUnits.parse(text, currency: currency) == null
        ? 'Montant invalide.'
        : null;
  };

  static int? amountOf(String? value, String currency) {
    final text = clean(value);
    return text == null ? null : MinorUnits.parse(text, currency: currency);
  }
}

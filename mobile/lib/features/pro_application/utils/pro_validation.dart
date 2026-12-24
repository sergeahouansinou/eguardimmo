import 'dart:math' as math;

/// Règles de saisie de l'assistant, alignées sur la validation du serveur
/// (clé de Luhn du SIREN, SIRET commençant par le SIREN, mobile +33).
abstract final class ProValidation() {
  static const nameMissing = 'Renseignez votre prénom et votre nom.';
  static const identityMissing =
      'Ajoutez une pièce d’identité (CNI, passeport ou permis).';
  static const agencyName = 'Le nom doit comporter au moins 2 caractères.';
  static const emailInvalid = 'Saisissez une adresse e-mail valide.';
  static const sectorMissing = 'Précisez votre secteur d’activité.';
  static const sirenLength = 'Le SIREN comporte 9 chiffres.';
  static const sirenInvalid = 'Ce numéro SIREN n’est pas valide.';
  static const siretLength = 'Le SIRET comporte 14 chiffres.';
  static const siretInvalid =
      'Ce numéro SIRET n’est pas valide ou ne correspond pas au SIREN.';
  static const phoneInvalid = 'Saisissez un numéro de téléphone valide.';
  static const addressMissing =
      'Adresse, code postal à 5 chiffres et ville sont obligatoires.';
  static const logoMissing = 'Le logo est obligatoire.';
  static const termsMissing =
      'Acceptez les conditions pour envoyer votre demande.';

  static const maxNameLength = 120;

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String digits(String value) => value.replaceAll(RegExp(r'\D'), '');

  static bool nameFilled(String value) => value.trim().isNotEmpty;

  static bool emailValid(String value) =>
      value.trim().length <= 254 && _email.hasMatch(value.trim());

  static bool postalCodeValid(String value) =>
      RegExp(r'^\d{5}$').hasMatch(value.trim());

  /// Numéro mobile ou fixe français saisi avec ou sans « 0 » initial ou « +33 »,
  /// ramené aux 9 chiffres qui suivent l'indicatif ; null s'il est invalide.
  static String? nationalPhone(String value) {
    var number = digits(value);
    if (number.startsWith('33') && number.length == 11) {
      number = number.substring(2);
    } else if (number.startsWith('0') && number.length == 10) {
      number = number.substring(1);
    }
    return RegExp(r'^[1-9]\d{8}$').hasMatch(number) ? number : null;
  }

  static String? sirenError(String value) {
    final number = digits(value);
    if (number.length != 9) return sirenLength;
    return luhn(number) ? null : sirenInvalid;
  }

  static String? siretError(String value, String siren) {
    if (value.trim().isEmpty) return null;
    final number = digits(value);
    if (number.length != 14) return siretLength;
    final sirenDigits = digits(siren);
    final sameSiren = sirenDigits.length != 9 || number.startsWith(sirenDigits);
    return sameSiren && siretValid(number) ? null : siretInvalid;
  }

  /// Luhn ; La Poste (356000000) a des SIRET valides si la somme des chiffres
  /// est un multiple de 5.
  static bool siretValid(String number) {
    if (number.startsWith('356000000')) {
      final sum = number.codeUnits.fold<int>(0, (a, c) => a + c - 48);
      return sum % 5 == 0;
    }
    return luhn(number);
  }

  static bool luhn(String number) {
    var sum = 0;
    for (var i = 0; i < number.length; i++) {
      var digit = number.codeUnitAt(number.length - 1 - i) - 48;
      if (i.isOdd) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
    }
    return sum % 10 == 0 && number.isNotEmpty;
  }

  /// `612345678` → `6 12 34 56 78`.
  static String formatNational(String number) {
    if (number.length != 9) return number;
    return [
      number[0],
      for (var i = 1; i < 9; i += 2) number.substring(i, math.min(i + 2, 9)),
    ].join(' ');
  }

  /// `732829320` → `732 829 320`.
  static String formatSiren(String value) =>
      digits(value)
          .replaceAllMapped(RegExp(r'(\d{3})(?=\d)'), (m) => '${m[1]} ');
}

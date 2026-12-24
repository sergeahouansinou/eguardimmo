import 'tenant_form_values.dart';

/// Reconnaît dans un texte collé (signature, message, carnet) les éléments
/// d'une fiche : nom, e-mail, téléphone, adresse. Rien n'est deviné au-delà.
abstract final class TenantTextParser() {
  static final RegExp _email = RegExp(r'[\w.+-]+@[\w-]+(?:\.[\w-]+)+');
  static final RegExp _phone = RegExp(r'(?<![\d])\+?\d[\d\s.]{7,18}\d(?![\d])');
  static final RegExp _postal = RegExp(
    r"\b(\d{5})\s+([A-Za-zÀ-ÿ][A-Za-zÀ-ÿ' -]+)",
  );
  static final RegExp _street = RegExp(
    r'^\d{1,4}\s*(?:bis|ter)?\s*,?\s+[A-Za-zÀ-ÿ].*$',
    caseSensitive: false,
  );

  static ({TenantFormValues values, int found}) parse(
    String text,
    TenantFormValues base,
  ) {
    var values = base;
    var found = 0;
    final lines = [
      for (final line in text.split(RegExp(r'[\r\n]+')))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final email = _email.firstMatch(text)?.group(0);
    if (email != null) {
      values = values.copyWith(email: email);
      found++;
    }
    final withoutEmail = text.replaceAll(_email, ' ');
    final postal = _postal.firstMatch(withoutEmail);
    final phone = _phone
        .allMatches(withoutEmail.replaceAll(_postal, ' '))
        .map((match) => match.group(0)!.trim())
        .firstOrNull;
    if (phone != null) {
      values = values.copyWith(phone: phone);
      found++;
    }
    if (postal != null) {
      values = values.copyWith(
        postalCode: postal.group(1),
        city: postal.group(2)!.trim(),
      );
      found += 2;
    }
    final street = lines.where(_street.hasMatch).firstOrNull;
    if (street != null) {
      final clean = street
          .replaceAll(_postal, '')
          .replaceAll(RegExp(r'[,\s]+$'), '');
      if (clean.isNotEmpty) {
        values = values.copyWith(line1: clean);
        found++;
      }
    }
    final name = lines.where(_looksLikeName).firstOrNull;
    if (name != null) {
      final words = name.split(RegExp(r'\s+'));
      values = values.copyWith(
        firstName: words.first,
        lastName: words.skip(1).join(' '),
      );
      found += 2;
    }
    return (values: values, found: found);
  }

  static bool _looksLikeName(String line) {
    if (RegExp(r'[\d@]').hasMatch(line)) return false;
    final words = line.split(RegExp(r'\s+'));
    return words.length >= 2 &&
        words.length <= 4 &&
        words.every(
          (word) => RegExp(r"^[A-ZÀ-Ý][A-Za-zÀ-ÿ'-]*$").hasMatch(word),
        );
  }
}

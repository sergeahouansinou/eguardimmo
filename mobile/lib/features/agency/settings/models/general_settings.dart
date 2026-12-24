import '../../../../core/utils/json_reader.dart';

enum DocumentLanguage(final String wire, final String label) {
  fr('fr', 'Français'),
  en('en', 'English');

  static DocumentLanguage parse(String wire) {
    for (final language in values) {
      if (language.wire == wire) return language;
    }
    throw FormatException('« document_language » : valeur inconnue « $wire »');
  }
}

/// Langue des documents et coordonnées bancaires de l'agence : le reste de la
/// section « Général » vit dans l'identité légale et dans le fuseau de
/// l'organisation.
class const GeneralSettings({
  required final DocumentLanguage documentLanguage,
  required final String? bankHolder,
  required final String? iban,
  required final String? bic,
}) {
  factory GeneralSettings.fromJson(Map<String, Object?> json) =>
      GeneralSettings(
        documentLanguage: DocumentLanguage.parse(
          Json.string(json, 'document_language'),
        ),
        bankHolder: Json.stringOrNull(json, 'bank_holder'),
        iban: Json.stringOrNull(json, 'iban'),
        bic: Json.stringOrNull(json, 'bic'),
      );

  Map<String, Object?> toJson() => {
    'document_language': documentLanguage.wire,
    'bank_holder': bankHolder,
    'iban': iban,
    'bic': bic,
  };
}

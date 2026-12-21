import '../models/certificate_type.dart';
import '../models/subject_option.dart';

/// Contrôles locaux avant envoi, calqués sur les règles du serveur
/// (`CreateCertificateRequest`, `CertificateDataSchema`). Ils évitent un
/// aller-retour ; le serveur garde le dernier mot.
class const CertificateFormRules({
  required final bool isRenewal,
  required final CertificateType? type,
  required final SubjectOption? subject,
  required final String reference,
  required final DateTime issuedOn,
  required final DateTime? expiresOn,
  required final Map<String, String> raw,
  required final bool hasAttachment,
}) {
  static const maxReference = 120;

  /// Champ du formulaire → message ; vide quand tout est valide.
  Map<String, String> validate() {
    final problems = <String, String>{};
    if (type == null) problems['type'] = 'Choisissez le type de pièce.';
    if (!isRenewal && subject == null) {
      problems['subject'] = 'Choisissez l’objet concerné.';
    }
    if (reference.trim().length > maxReference) {
      problems['reference'] = '$maxReference caractères au maximum.';
    }
    if (expiresOn != null && expiresOn!.isBefore(issuedOn)) {
      problems['expires_on'] =
          'L’échéance ne peut pas précéder la date d’émission.';
    }
    if (!isRenewal && !hasAttachment) {
      problems['file'] = 'Joignez le justificatif de la pièce.';
    }
    for (final field in type?.fields ?? const <CertificateField>[]) {
      final message = _fieldProblem(field, raw[field.key]);
      if (message != null) problems['values.${field.key}'] = message;
    }
    return problems;
  }

  /// Valeurs saisies converties selon le schéma du type ; les champs vides
  /// sont omis. À n'appeler qu'après une validation sans erreur.
  Map<String, Object?> typedValues() => {
    for (final field in type?.fields ?? const <CertificateField>[])
      if (raw[field.key] case final text? when text.trim().isNotEmpty)
        field.key: _convert(field, text.trim()),
  };

  static Object _convert(CertificateField field, String text) =>
      switch (field.kind) {
        FieldKind.integer => int.parse(_digits(text)),
        FieldKind.number => num.parse(text.replaceAll(',', '.')),
        FieldKind.boolean => text == 'true',
        FieldKind.string || FieldKind.date => text,
      };

  static String _digits(String text) =>
      text.replaceAll(RegExp(r'[\s\u00A0\u202F]'), '');

  static String? _fieldProblem(CertificateField field, String? input) {
    final text = input?.trim() ?? '';
    if (text.isEmpty) return field.isRequired ? 'Champ obligatoire.' : null;
    if (field.choices.isNotEmpty && !field.choices.contains(text)) {
      return 'Choisissez une des valeurs proposées.';
    }
    final number = switch (field.kind) {
      FieldKind.integer => int.tryParse(_digits(text)),
      FieldKind.number => num.tryParse(text.replaceAll(',', '.')),
      _ => null,
    };
    switch (field.kind) {
      case FieldKind.integer:
        if (number == null) return 'Saisissez un nombre entier.';
      case FieldKind.number:
        if (number == null) return 'Saisissez un nombre.';
      case FieldKind.date:
        if (DateTime.tryParse(text) == null) {
          return 'Saisissez une date valide.';
        }
      case FieldKind.boolean:
        if (text != 'true' && text != 'false') {
          return 'Répondez par oui ou non.';
        }
      case FieldKind.string:
        if (text.length > 500) return '500 caractères au maximum.';
    }
    if (number != null) {
      if (field.min != null && number < field.min!) {
        return 'Au moins ${_plain(field.min!)}.';
      }
      if (field.max != null && number > field.max!) {
        return 'Au plus ${_plain(field.max!)}.';
      }
    }
    return null;
  }

  static String _plain(num value) =>
      value == value.roundToDouble() ? '${value.toInt()}' : '$value';
}

import '../../../../core/utils/json_reader.dart';

enum FieldKind() {
  string,
  integer,
  number,
  boolean,
  date;

  static FieldKind parse(String value) => switch (value) {
    'string' => string,
    'integer' => integer,
    'number' => number,
    'boolean' => boolean,
    'date' => date,
    _ => throw FormatException('Type de champ inconnu : $value'),
  };
}

/// Champ dynamique d'un type de pièce (`metadata.data_schema`). Le serveur
/// n'envoie ni libellé ni ordre fixe : le libellé vient de [CertificateFieldLabels].
class const CertificateField({
  required final String key,
  required final FieldKind kind,
  final bool isRequired = false,
  final List<String> choices = const [],
  final num? min,
  final num? max,
}) {
  factory CertificateField.fromJson(String key, Map<String, Object?> json) {
    final choices = json['enum'];
    final min = json['min'];
    final max = json['max'];
    return CertificateField(
      key: key,
      kind: FieldKind.parse(Json.string(json, 'type')),
      isRequired: json['required'] == true,
      choices: choices == null ? const [] : Json.strings(json, 'enum'),
      min: min is num ? min : null,
      max: max is num ? max : null,
    );
  }
}

class const CertificateType({
  required final String id,
  required final String key,
  required final String label,
  required final int position,
  final String? semanticKey,
  final int? defaultValidityMonths,
  final int reminderDays = 0,
  final List<CertificateField> fields = const [],
}) {
  factory CertificateType.fromJson(Map<String, Object?> json) {
    final metadata = Json.child(json, 'metadata');
    final labels = Json.child(json, 'labels');
    final key = Json.string(json, 'key');
    final schema = switch (metadata['data_schema']) {
      final Map<String, Object?> schema => schema,
      null => const <String, Object?>{},
      final List<Object?> empty when empty.isEmpty => const <String, Object?>{},
      _ => throw const FormatException('data_schema : objet attendu'),
    };
    return CertificateType(
      id: Json.string(json, 'id'),
      key: key,
      label: _label(labels, key),
      position: Json.integer(json, 'position'),
      semanticKey: Json.stringOrNull(json, 'semantic_key'),
      defaultValidityMonths: Json.integerOrNull(
        metadata,
        'default_validity_months',
      ),
      reminderDays: Json.integerOrNull(metadata, 'reminder_days') ?? 0,
      fields: [
        for (final entry in schema.entries)
          CertificateField.fromJson(
            entry.key,
            Json.object(entry.value, entry.key),
          ),
      ],
    );
  }

  static String _label(Map<String, Object?> labels, String key) {
    final french = labels['fr'];
    if (french is String && french.isNotEmpty) return french;
    for (final value in labels.values) {
      if (value is String && value.isNotEmpty) return value;
    }
    return key;
  }

  bool get hasFields => fields.isNotEmpty;
}

/// Libellés français des champs connus du référentiel ; un champ ajouté par
/// l'organisation garde sa clé lisible.
abstract final class CertificateFieldLabels() {
  static const _known = {
    'energy_class': 'Classe énergétique',
    'ghg_class': 'Classe d’émission de gaz à effet de serre',
    'guaranteed_amount': 'Montant garanti',
  };

  static String of(String key) {
    final known = _known[key];
    if (known != null) return known;
    final words = key.replaceAll('_', ' ');
    return '${words[0].toUpperCase()}${words.substring(1)}';
  }
}

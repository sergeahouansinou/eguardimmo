import '../../../../core/utils/json_reader.dart';

Map<String, String> _labels(Map<String, Object?> json, String key) {
  final raw = Json.child(json, key);
  return {for (final entry in raw.entries) entry.key: _text(entry.value, key)};
}

String _text(Object? value, String where) {
  if (value is String) return value;
  throw FormatException('« $where » : libellé texte attendu');
}

String _label(Map<String, String> labels, String fallback) =>
    labels['fr'] ?? labels.values.firstOrNull ?? fallback;

class const CatalogTerm({
  required final String id,
  required final String key,
  required final Map<String, String> labels,
  final String? semanticKey,
}) {
  factory CatalogTerm.fromJson(Map<String, Object?> json) => CatalogTerm(
    id: Json.string(json, 'id'),
    key: Json.string(json, 'key'),
    labels: _labels(json, 'labels'),
    semanticKey: Json.stringOrNull(json, 'semantic_key'),
  );

  String get label => _label(labels, key);
}

enum CustomFieldType(final String key) {
  text('text'),
  number('number'),
  money('money'),
  date('date'),
  boolean('bool'),
  select('select'),
  multiselect('multiselect'),
  term('term'),
  url('url');

  static CustomFieldType parse(String key) {
    for (final type in values) {
      if (type.key == key) return type;
    }
    throw FormatException('Type de champ inconnu : $key');
  }
}

class const FieldOption({
  required final String key,
  required final Map<String, String> labels,
}) {
  String get label => _label(labels, key);
}

class const CustomFieldDefinition({
  required final String id,
  required final String key,
  required final Map<String, String> labels,
  required final CustomFieldType type,
  final String? vocabulary,
  required final List<FieldOption> options,
  required final bool isRequired,
  required final int position,
  required final bool archived,
}) {
  factory CustomFieldDefinition.fromJson(Map<String, Object?> json) {
    final options = json['options'];
    return CustomFieldDefinition(
      id: Json.string(json, 'id'),
      key: Json.string(json, 'key'),
      labels: _labels(json, 'labels'),
      type: CustomFieldType.parse(Json.string(json, 'type')),
      vocabulary: Json.stringOrNull(json, 'vocabulary'),
      options: options == null
          ? const []
          : [
              for (final entry in Json.list(options, 'options'))
                FieldOption(
                  key: Json.string(Json.object(entry, 'option'), 'key'),
                  labels: _labels(Json.object(entry, 'option'), 'labels'),
                ),
            ],
      isRequired: Json.boolean(json, 'required'),
      position: Json.integer(json, 'position'),
      archived: Json.boolean(json, 'archived'),
    );
  }

  String get label => _label(labels, key);

  String optionLabel(String optionKey) {
    for (final option in options) {
      if (option.key == optionKey) return option.label;
    }
    return optionKey;
  }
}

class const FieldValueText({
  required final String label,
  required final String text,
}) {}

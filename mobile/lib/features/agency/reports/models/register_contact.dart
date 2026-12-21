import '../../../../core/utils/json_reader.dart';

class const RegisterContactCategory({
  required final String id,
  required final String label,
  required final String? semanticKey,
}) {
  factory RegisterContactCategory.fromJson(Map<String, Object?> json) =>
      RegisterContactCategory(
        id: Json.string(json, 'id'),
        label: Json.string(json, 'label'),
        semanticKey: Json.stringOrNull(json, 'semantic_key'),
      );
}

enum RegisterContactKind(final String label) {
  person('Personne'),
  company('Société');

  static RegisterContactKind parse(String value) => switch (value) {
    'person' => person,
    'company' => company,
    _ => throw FormatException('Type de contact inconnu : $value'),
  };
}

class const RegisterContact({
  required final String id,
  required final String displayName,
  required final RegisterContactKind kind,
  required final String? profession,
  required final List<RegisterContactCategory> categories,
  required final bool isGuarantor,
  required final String? phone,
  required final String? email,
  required final int propertyCount,
  required final String? propertyLabel,
}) {
  factory RegisterContact.fromJson(Map<String, Object?> json) {
    final properties = Json.child(json, 'properties');
    return RegisterContact(
      id: Json.string(json, 'id'),
      displayName: Json.string(json, 'display_name'),
      kind: RegisterContactKind.parse(Json.string(json, 'kind')),
      profession: Json.stringOrNull(json, 'profession'),
      categories: [
        for (final entry in Json.list(json['categories'], 'categories'))
          RegisterContactCategory.fromJson(Json.object(entry, 'catégorie')),
      ],
      isGuarantor: Json.boolean(json, 'is_guarantor'),
      phone: Json.stringOrNull(json, 'phone'),
      email: Json.stringOrNull(json, 'email'),
      propertyCount: Json.integer(properties, 'count'),
      propertyLabel: Json.stringOrNull(properties, 'label'),
    );
  }

  bool hasSemantic(String key) => categories.any((c) => c.semanticKey == key);

  String get categoriesText => [
    for (final category in categories) category.label,
    if (isGuarantor) 'Caution',
  ].join(' · ');

  String get propertiesText => switch (propertyCount) {
    0 => 'Aucun bien suivi',
    1 => propertyLabel ?? '1 bien suivi',
    final n => '$n biens suivis',
  };
}

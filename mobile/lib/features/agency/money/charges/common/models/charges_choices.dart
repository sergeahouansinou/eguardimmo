import '../../../../../../core/utils/json_reader.dart';

class const PropertyChoice(final String id, final String name) {
  factory PropertyChoice.fromJson(Map<String, Object?> json) =>
      PropertyChoice(Json.string(json, 'id'), Json.string(json, 'name'));
}

class const UnitChoice(
  final String id,
  final String reference, {
  final int? surfaceHundredths,
}) {
  factory UnitChoice.fromJson(Map<String, Object?> json) => UnitChoice(
    Json.string(json, 'id'),
    Json.string(json, 'reference'),
    surfaceHundredths: Json.integerOrNull(json, 'surface_hundredths'),
  );
}

/// Terme d'un vocabulaire du catalogue (catégorie de dépense, rubrique de
/// charge) : `key` est ce que le serveur attend pour une rubrique.
class const TermChoice(
  final String id,
  final String key,
  final String label, {
  final bool recoverableByDefault = false,
  final String? semanticKey,
}) {
  factory TermChoice.fromJson(Map<String, Object?> json) {
    final labels = Json.child(json, 'labels');
    final label = labels['fr'] ?? labels.values.firstOrNull;
    if (label is! String) {
      throw const FormatException('Terme sans libellé');
    }
    final metadata = Json.childOrNull(json, 'metadata');
    return TermChoice(
      Json.string(json, 'id'),
      Json.string(json, 'key'),
      label,
      recoverableByDefault: metadata?['recoverable_by_default'] == true,
      semanticKey: Json.stringOrNull(json, 'semantic_key'),
    );
  }
}

/// Ce que les formulaires et filtres de charges partagent : devise de
/// l'organisation (donnée par le serveur), biens, catégories et rubriques.
class const ChargesChoices({
  required final String currency,
  required final List<PropertyChoice> properties,
  required final List<TermChoice> categories,
  required final List<TermChoice> rubrics,
}) {
  String propertyName(String? id) =>
      properties.where((p) => p.id == id).firstOrNull?.name ?? 'Bien';

  String categoryLabel(String? id) =>
      categories.where((c) => c.id == id).firstOrNull?.label ?? 'Catégorie';

  String rubricLabel(String key) =>
      rubrics.where((r) => r.key == key).firstOrNull?.label ?? key;
}

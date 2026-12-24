import '../../../../core/utils/json_reader.dart';

enum ElementCondition(final String key, final String label, final String hint) {
  ok('ok', 'OK', 'Aucun défaut'),
  fresh('new', 'Neuf', 'Jamais utilisé'),
  damaged('damaged', 'Endommagé', 'Usure ou dégât léger'),
  missing('missing', 'Manquant', 'Élément absent'),
  broken('broken', 'Cassé', 'Hors d’usage');

  static ElementCondition parse(String value) => switch (value) {
    'ok' => ok,
    'new' => fresh,
    'damaged' => damaged,
    'missing' => missing,
    'broken' => broken,
    _ => throw FormatException('État d’élément inconnu : $value'),
  };

  bool get defect => this == damaged || this == missing || this == broken;
}

class const ElementPhotoRef({
  required final String id,
  required final int position,
}) {
  factory ElementPhotoRef.fromJson(Map<String, Object?> json) =>
      ElementPhotoRef(
        id: Json.string(json, 'id'),
        position: Json.integer(json, 'position'),
      );
}

/// Ligne saisie sur place : une pièce, un type d'élément et son état. Les
/// lignes sont en ajout seul côté serveur.
class const InspectionElement({
  required final String id,
  required final String zone,
  required final String type,
  required final ElementCondition condition,
  required final String? comment,
  required final String? meterReading,
  required final List<ElementPhotoRef> photos,
  required final int position,
}) {
  factory InspectionElement.fromJson(Map<String, Object?> json) =>
      InspectionElement(
        id: Json.string(json, 'id'),
        zone: Json.string(json, 'zone'),
        type: Json.string(json, 'type'),
        condition: ElementCondition.parse(Json.string(json, 'condition')),
        comment: Json.stringOrNull(json, 'comment'),
        meterReading: Json.stringOrNull(json, 'meter_reading'),
        photos: [
          for (final photo in Json.list(json['photos'], 'photos'))
            ElementPhotoRef.fromJson(Json.object(photo, 'photo')),
        ]..sort((a, b) => a.position.compareTo(b.position)),
        position: Json.integer(json, 'position'),
      );

  /// « 142.380 » devient « 142,380 » : la virgule est le séparateur affiché.
  String? get meterLabel => meterReading?.replaceFirst('.', ',');
}

String elementsCountLabel(int count) => switch (count) {
  0 => 'Aucun élément',
  1 => '1 élément',
  _ => '$count éléments',
};

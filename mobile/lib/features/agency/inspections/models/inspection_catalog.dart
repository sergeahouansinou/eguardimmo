import '../../../../core/utils/json_reader.dart';

enum CatalogKind(
  final String path,
  final String singular,
  final String gender,
) {
  zone('inspection-zones', 'zone', 'e'),
  type('inspection-element-types', 'type', ''),
}

/// Entrée d'un catalogue de suggestions : le catalogue de base (`system`) ne
/// se modifie pas, les entrées de l'agence oui.
class const CatalogEntry({
  required final String id,
  required final String name,
  required final bool system,
  final int? floor,
}) {
  factory CatalogEntry.fromJson(Map<String, Object?> json) => CatalogEntry(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
    system: Json.boolean(json, 'system'),
    floor: Json.integerOrNull(json, 'floor'),
  );

  static String floorLabel(int floor) => switch (floor) {
    0 => 'Rez-de-chaussée',
    < 0 => 'Sous-sol',
    _ => 'Étage $floor',
  };

  String? get floorText => floor == null ? null : floorLabel(floor!);
}

class const InspectionCatalogs({
  required final List<CatalogEntry> zones,
  required final List<CatalogEntry> types,
}) {}

import 'place_draft.dart';

/// Découpe une adresse collée (une ligne ou plusieurs, séparées par des
/// virgules ou des retours à la ligne) sans jamais écraser un champ rempli par
/// une valeur vide. Renvoie null si rien n'est reconnu.
abstract final class AddressTextParser() {
  static final _postalCity = RegExp(r'^(\d{4,6})\s+(.+)$');
  static final _startsWithNumber = RegExp(
    r'^\d+\s*(bis|ter)?\b',
    caseSensitive: false,
  );

  static PlaceDraft? parse(String raw, PlaceDraft current) {
    final parts = [
      for (final part in raw.split(RegExp(r'[,\n;]')))
        if (part.trim().isNotEmpty) part.trim(),
    ];
    if (parts.isEmpty) return null;
    String? postal;
    String? city;
    final rest = <String>[];
    for (final part in parts) {
      final match = _postalCity.firstMatch(part);
      if (match != null && postal == null) {
        postal = match.group(1);
        city = match.group(2);
      } else {
        rest.add(part);
      }
    }
    String? name;
    String? line1;
    String? line2;
    final streetIndex = rest.indexWhere(_startsWithNumber.hasMatch);
    if (streetIndex >= 0) {
      line1 = rest[streetIndex];
      if (streetIndex > 0) name = rest.first;
      if (streetIndex + 1 < rest.length) line2 = rest[streetIndex + 1];
    } else if (rest.isNotEmpty) {
      line1 = rest.first;
      if (rest.length > 1) line2 = rest[1];
    }
    if (postal == null && line1 == null) return null;
    return current.copyWith(
      name: name,
      line1: line1,
      line2: line2,
      postalCode: postal,
      city: city,
    );
  }
}

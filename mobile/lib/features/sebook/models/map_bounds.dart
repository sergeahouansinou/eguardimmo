/// Rectangle visible de la carte, en degrés décimaux.
class const MapBounds({
  required final double south,
  required final double west,
  required final double north,
  required final double east,
}) {
  /// Au-delà de ce décalage relatif (part de la taille de la zone), la zone
  /// interrogée n'est plus celle que l'on voit.
  static const _movedShare = .12;

  double get centerLatitude => (south + north) / 2;

  double get centerLongitude => (west + east) / 2;

  double get latitudeSpan => north - south;

  double get longitudeSpan => east - west;

  bool differsFrom(MapBounds other) {
    final spanChange =
        (latitudeSpan - other.latitudeSpan).abs() / other.latitudeSpan;
    return spanChange > _movedShare ||
        (centerLatitude - other.centerLatitude).abs() >
            other.latitudeSpan * _movedShare ||
        (centerLongitude - other.centerLongitude).abs() >
            other.longitudeSpan * _movedShare;
  }

  /// Paramètres de requête : six décimales au plus, comme l'exige l'API.
  Map<String, String> toQuery() => {
    'south': south.toStringAsFixed(6),
    'west': west.toStringAsFixed(6),
    'north': north.toStringAsFixed(6),
    'east': east.toStringAsFixed(6),
  };

  @override
  bool operator ==(Object other) =>
      other is MapBounds &&
      other.south == south &&
      other.west == west &&
      other.north == north &&
      other.east == east;

  @override
  int get hashCode => Object.hash(south, west, north, east);
}

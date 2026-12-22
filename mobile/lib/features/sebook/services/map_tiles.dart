import 'package:flutter_map/flutter_map.dart';

/// Fond de carte : modèle d'URL et attribution viennent de la configuration ;
/// [providerFactory] permet de substituer le réseau (tests).
class const MapTiles({
  required final String urlTemplate,
  required final String attribution,
  final TileProvider Function()? providerFactory,
}) {
  TileProvider provider() => providerFactory?.call() ?? NetworkTileProvider();
}

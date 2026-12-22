import 'dart:convert';

import 'package:eguardimmo/features/sebook/services/device_locator.dart';
import 'package:eguardimmo/features/sebook/services/map_tiles.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

const _transparentPixel =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

/// Tuiles transparentes : aucune requête réseau dans les tests.
class BlankTileProvider() extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(base64Decode(_transparentPixel));
}

MapTiles blankTiles() => MapTiles(
  urlTemplate: 'https://tuiles.test/{z}/{x}/{y}.png',
  attribution: '© contributeurs OpenStreetMap',
  providerFactory: BlankTileProvider.new,
);

/// Position scriptée : la réponse est fixée par le test.
class FakeDeviceLocator(var LocationOutcome outcome) implements DeviceLocator {
  int calls = 0;

  @override
  Future<LocationOutcome> locate() async {
    calls++;
    return outcome;
  }
}

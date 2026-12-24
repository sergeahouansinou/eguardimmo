import 'dart:async';

import 'package:geolocator/geolocator.dart';

sealed class const LocationOutcome() {}

final class const LocationFound(final double latitude, final double longitude)
    extends LocationOutcome {}

final class const LocationUnavailable(final String message)
    extends LocationOutcome {}

/// Position de l'appareil, demandée une fois à la fois, jamais en continu ;
/// rien n'est conservé ni envoyé.
class const DeviceLocator() {
  static const _timeout = Duration(seconds: 12);

  Future<LocationOutcome> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationUnavailable(
          'La localisation est désactivée sur cet appareil. Activez-la dans les réglages.',
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      switch (permission) {
        case LocationPermission.denied:
          return const LocationUnavailable(
            'Position refusée. Autorisez-la pour centrer la carte sur vous.',
          );
        case LocationPermission.deniedForever:
          return const LocationUnavailable(
            'Position bloquée pour l’application. Autorisez-la dans les réglages de l’appareil.',
          );
        case LocationPermission.unableToDetermine:
          return const LocationUnavailable(
            'Position indisponible pour le moment. Réessayez.',
          );
        case LocationPermission.whileInUse || LocationPermission.always:
          break;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: _timeout,
        ),
      );
      return LocationFound(position.latitude, position.longitude);
    } on TimeoutException {
      return const LocationUnavailable(
        'Position introuvable pour le moment. Réessayez dans un endroit dégagé.',
      );
    } on LocationServiceDisabledException {
      return const LocationUnavailable(
        'La localisation est désactivée sur cet appareil. Activez-la dans les réglages.',
      );
    } on PermissionDeniedException {
      return const LocationUnavailable(
        'Position refusée. Autorisez-la pour centrer la carte sur vous.',
      );
    }
  }
}

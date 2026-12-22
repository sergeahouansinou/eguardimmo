import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/deep_link_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la racine des réservations est un lien accepté', () {
    expect(
      DeepLinkGuard.isAllowed(Uri.parse(RouteName.agencyReservationsHome)),
      isTrue,
    );
  });

  test('la saisie, le calendrier et la fiche ne s’ouvrent pas par lien', () {
    for (final path in [
      RouteName.agencyReservationNew,
      RouteName.agencyReservationCalendar,
      RouteName.agencyReservation,
      '${RouteName.agencyReservation}/01a1ef81-b000-7000-8000-000000000089',
    ]) {
      expect(DeepLinkGuard.isAllowed(Uri.parse(path)), isFalse, reason: path);
    }
  });
}

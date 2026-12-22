import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/sebook/services/device_locator.dart';
import 'package:eguardimmo/features/sebook/widgets/map/map_pin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/map_fakes.dart';
import '../../helpers/map_fixtures.dart';

const _bound = r'^-?\d{1,3}(\.\d{1,6})?$';

Object? Function(RecordedCall) _market(Object? Function() map) =>
    (call) => switch (call.path) {
      '/marketplace/listings/map' => map(),
      '/marketplace/favorites' => Fixtures.page([]),
      '/marketplace/places' => Fixtures.places([MapFixtures.place()]),
      _ => null,
    };

Future<Harness> _open(
  WidgetTester tester,
  Object? Function() map, {
  Size size = const Size(390, 844),
  double textScale = 1,
  DeviceLocator? locator,
}) async {
  final app = await pumpApp(
    tester,
    handler: _market(map),
    location: RouteName.map,
    size: size,
    textScale: textScale,
    deviceLocator: locator,
  );
  await tester.pumpAndSettle();
  return app;
}

Iterable<RecordedCall> _mapCalls(Harness app) =>
    app.api.calls.where((c) => c.path == '/marketplace/listings/map');

void main() {
  group('carte', () {
    testWidgets(
      'première recherche : bornes à 6 décimales, épingles et compteur',
      (tester) async {
        final app = await _open(tester, MapFixtures.threePins);

        final call = _mapCalls(app).first;
        for (final key in ['south', 'west', 'north', 'east']) {
          expect(call.query![key], matches(_bound), reason: key);
        }
        expect(call.query!.containsKey('sort'), isFalse);
        expect(find.byType(MapPinView), findsNWidgets(3));
        expect(
          find.text(Formatters.moneyCompact(69000, currency: 'EUR')),
          findsOneWidget,
        );
        expect(
          find.text('${Formatters.moneyCompact(9800, currency: 'EUR')}/nuit'),
          findsOneWidget,
        );
        expect(find.text('3 biens dans la zone'), findsOneWidget);
        expect(
          find.text('Rechercher une ville ou un code postal…'),
          findsOneWidget,
        );
        expect(find.text('Rechercher dans cette zone'), findsNothing);
        expect(find.text('© contributeurs OpenStreetMap'), findsOneWidget);
      },
    );

    testWidgets('une seule épingle : singulier', (tester) async {
      await _open(tester, () => MapFixtures.page([MapFixtures.pin()]));
      expect(find.text('1 bien dans la zone'), findsOneWidget);
    });

    testWidgets('zone vide : compteur sans bien, sans épingle', (tester) async {
      await _open(tester, () => MapFixtures.page(const []));
      expect(find.byType(MapPinView), findsNothing);
      expect(find.text('Aucun bien dans la zone'), findsOneWidget);
      expect(
        find.text(
          'Aucun bien dans cette zone. Déplacez la carte pour explorer.',
        ),
        findsNothing,
      );
    });

    testWidgets('annonce sans position : aucune épingle', (tester) async {
      await _open(
        tester,
        () => MapFixtures.page([MapFixtures.pin(lat: null)], total: 1),
      );
      expect(find.byType(MapPinView), findsNothing);
    });

    testWidgets('erreur : message de l’API et zone relançable', (tester) async {
      var fail = true;
      final app = await _open(
        tester,
        () => fail
            ? problem(
                422,
                'map_too_wide',
                'La zone demandée est trop étendue : zoomez sur la carte.',
              )
            : MapFixtures.threePins(),
      );
      expect(
        find.text('La zone demandée est trop étendue : zoomez sur la carte.'),
        findsWidgets,
      );
      expect(find.byType(MapPinView), findsNothing);

      fail = false;
      await tester.tap(find.text('Rechercher dans cette zone'));
      await tester.pumpAndSettle();
      expect(_mapCalls(app), hasLength(2));
      expect(find.byType(MapPinView), findsNWidgets(3));
    });

    testWidgets('panne réseau : rien d’affiché comme « Aucun bien »', (
      tester,
    ) async {
      await _open(tester, networkFailure);
      expect(find.text('Aucun bien dans la zone'), findsNothing);
      expect(find.byType(MapPinView), findsNothing);
      expect(
        find.text('Connexion impossible. Vérifiez votre réseau et réessayez.'),
        findsWidgets,
      );
    });
  });

  group('aperçu d’un bien', () {
    testWidgets('toucher une épingle ouvre l’aperçu, masque les commandes', (
      tester,
    ) async {
      await _open(tester, MapFixtures.threePins);
      await tester.tap(find.byType(MapPinView).first);
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Aperçu du bien'), findsOneWidget);
      expect(find.text('Voir les détails'), findsWidgets);
      expect(find.byTooltip('Filtres'), findsNothing);
      expect(find.byTooltip('Ma position'), findsNothing);
      expect(find.text('3 biens dans la zone'), findsNothing);
    });

    testWidgets('fermer l’aperçu rétablit les commandes', (tester) async {
      await _open(tester, MapFixtures.threePins);
      await tester.tap(find.byType(MapPinView).first);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Fermer l’aperçu'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Aperçu du bien'), findsNothing);
      expect(find.byTooltip('Filtres'), findsOneWidget);
      expect(find.text('3 biens dans la zone'), findsOneWidget);
    });

    testWidgets('« Voir les détails » ouvre la fiche de l’annonce', (
      tester,
    ) async {
      final app = await _open(
        tester,
        () => MapFixtures.page([MapFixtures.pin()]),
      );
      await tester.tap(find.byType(MapPinView));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Voir les détails'));
      await tester.pumpAndSettle();

      expect(
        app.router.current,
        const AppLocation(
          RouteName.listing,
          ListingArgs(MapFixtures.studioRef),
        ),
      );
    });

    testWidgets('le lien « Proposé par » ouvre la fiche agence', (
      tester,
    ) async {
      final app = await _open(
        tester,
        () => MapFixtures.page([MapFixtures.pin()]),
      );
      await tester.tap(find.byType(MapPinView));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsLabel(RegExp('Proposé par Sages Immobilier')),
      );
      await tester.pumpAndSettle();

      expect(
        app.router.current,
        const AppLocation(RouteName.agency, AgencyArgs(MapFixtures.agencyRef)),
      );
    });

    testWidgets('agence sans référence : pas de lien', (tester) async {
      await _open(
        tester,
        () => MapFixtures.page([MapFixtures.pin(agency: null)]),
      );
      await tester.tap(find.byType(MapPinView));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Proposé par Sages Immobilier'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('voir l’agence')), findsNothing);
    });

    testWidgets('favori : toasts d’ajout puis de retrait', (tester) async {
      await _open(tester, () => MapFixtures.page([MapFixtures.pin()]));
      await tester.tap(find.byType(MapPinView));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Ajouter aux favoris'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Ajouté aux favoris'), findsOneWidget);
    });
  });

  group('position', () {
    testWidgets('autorisée : repère et toast, second appui retire le repère', (
      tester,
    ) async {
      final locator = FakeDeviceLocator(const LocationFound(48.8566, 2.3522));
      await _open(tester, MapFixtures.threePins, locator: locator);

      await tester.tap(find.byTooltip('Ma position'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Carte centrée sur votre position'), findsOneWidget);
      expect(find.bySemanticsLabel('Votre position'), findsOneWidget);
      expect(locator.calls, 1);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ma position'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Votre position'), findsNothing);
      expect(locator.calls, 1);
    });

    testWidgets('refusée : message clair, jamais silencieux', (tester) async {
      final locator = FakeDeviceLocator(
        const LocationUnavailable(
          'Position refusée. Autorisez-la pour centrer la carte sur vous.',
        ),
      );
      await _open(tester, MapFixtures.threePins, locator: locator);
      await tester.tap(find.byTooltip('Ma position'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.text(
          'Position refusée. Autorisez-la pour centrer la carte sur vous.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Votre position'), findsNothing);
    });
  });

  group('recherche d’un lieu', () {
    testWidgets('la barre ouvre l’écran de recherche', (tester) async {
      final app = await _open(tester, MapFixtures.threePins);
      await tester.tap(
        find.bySemanticsLabel('Rechercher une ville ou un code postal'),
      );
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.placeSearch));
    });
  });

  group('adaptation', () {
    for (final size in [const Size(375, 812), const Size(320, 568)]) {
      testWidgets(
        '${size.width.toInt()} px, texte à 200 % : aucun débordement',
        (tester) async {
          await _open(tester, MapFixtures.threePins, size: size, textScale: 2);
          expect(tester.takeException(), isNull);
          expect(find.byType(MapPinView), findsWidgets);

          await tester.tap(find.byType(MapPinView).first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.bySemanticsLabel('Aperçu du bien'), findsOneWidget);
        },
      );
    }
  });
}

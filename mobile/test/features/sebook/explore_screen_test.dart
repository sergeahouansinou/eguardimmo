import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

Object? _explore(RecordedCall call) {
  if (call.path == '/marketplace/listings') {
    return Fixtures.listingsPage([
      Fixtures.listing(),
      Fixtures.listing(ref: 't4w6y8z2c5hd', title: 'Loft vue Saône'),
    ]);
  }
  if (call.path == '/marketplace/favorites') return Fixtures.page([]);
  return null;
}

const _tall = Size(390, 3000);

void main() {
  testWidgets(
    'affiche les annonces issues de l’API et la barre de navigation',
    (tester) async {
      await pumpApp(tester, handler: _explore, size: _tall);

      expect(find.text('Studio lumineux, Presqu’île'), findsWidgets);
      expect(find.text('Loft vue Saône'), findsOneWidget);
      for (final label in ['Explorer', 'Séjours', 'Messages', 'Compte']) {
        expect(find.text(label), findsWidgets);
      }
    },
  );

  testWidgets('annonce sans ville ni hôte : carte affichée', (tester) async {
    await pumpApp(
      tester,
      handler: (call) => call.path == '/marketplace/listings'
          ? Fixtures.listingsPage([
              Fixtures.listing(city: null, hostName: null),
            ])
          : _explore(call),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Studio lumineux, Presqu’île'), findsWidgets);
    expect(find.text('Annonceur SeBook'), findsOneWidget);
  });

  testWidgets('liste vide : message dédié', (tester) async {
    await pumpApp(
      tester,
      handler: (call) => call.path == '/marketplace/listings'
          ? Fixtures.listingsPage([])
          : _explore(call),
    );
    expect(find.text('Aucune annonce'), findsOneWidget);
  });

  testWidgets('échec réseau puis reprise', (tester) async {
    var fail = true;
    await pumpApp(
      tester,
      size: _tall,
      handler: (call) {
        if (call.path == '/marketplace/listings' && fail) {
          return networkFailure();
        }
        return _explore(call);
      },
    );
    expect(find.textContaining('Connexion impossible'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Loft vue Saône'), findsOneWidget);
  });

  testWidgets('déconnecté : le cœur mène à la connexion, sans appel favoris', (
    tester,
  ) async {
    final app = await pumpApp(tester, handler: _explore, signedIn: false);
    await tester.tap(
      find.byTooltip('Ajouter aux favoris : Studio lumineux, Presqu’île'),
    );
    await tester.pumpAndSettle();

    expect(app.router.current, const AppLocation(RouteName.login));
    expect(
      app.api.calls.where((c) => c.path == '/marketplace/favorites'),
      isEmpty,
    );
  });

  testWidgets('pas de débordement à 320 px avec texte agrandi', (tester) async {
    await pumpApp(
      tester,
      handler: _explore,
      size: const Size(320, 2000),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Studio lumineux, Presqu’île'), findsWidgets);
  });

  group('accueil', () {
    Object? handler(RecordedCall call) => switch (call.path) {
      '/notifications/unread-count' => {
        'data': {'unread': 3},
      },
      _ => _explore(call),
    };

    testWidgets('en-tête : compte, notifications non lues, profils', (
      tester,
    ) async {
      await pumpApp(tester, handler: handler);

      expect(find.text('Jeanne Martin'), findsOneWidget);
      expect(find.text('Annonces à proximité'), findsOneWidget);
      expect(find.text('JM'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.byTooltip('Changer de profil'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsOneWidget);
    });

    testWidgets('déconnecté : « Se connecter » remplace les raccourcis', (
      tester,
    ) async {
      final app = await pumpApp(tester, handler: _explore, signedIn: false);

      expect(find.text('Se connecter'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsNothing);
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.login));
    });

    testWidgets('carte : prix, mots-clics et repères de l’annonce', (
      tester,
    ) async {
      await pumpApp(tester, handler: _explore, size: _tall);

      expect(find.text('Agence Rhône Immo'), findsWidgets);
      expect(find.text('#CourteDurée #Studio #Lyon'), findsWidgets);
      expect(find.textContaining('/nuit'), findsWidgets);
      expect(find.text('28 m²'), findsWidgets);
      expect(find.text('Annonces récentes'), findsOneWidget);
    });

    testWidgets('catégorie : filtre la liste, affiche le bandeau, s’efface', (
      tester,
    ) async {
      final app = await pumpApp(tester, handler: handler);
      expect(find.textContaining('filtre'), findsNothing);

      await tester.tap(find.text('Studio'));
      await tester.pumpAndSettle();
      expect(app.api.calls.last.query, containsPair('category', 'studio'));
      expect(find.text('1 filtre actif'), findsOneWidget);
      expect(find.text('Résultats'), findsOneWidget);

      await tester.tap(find.text('Effacer'));
      await tester.pumpAndSettle();
      expect(app.api.calls.last.query, isNot(contains('category')));
      expect(find.textContaining('filtre'), findsNothing);
      expect(find.text('Annonces récentes'), findsOneWidget);
    });

    testWidgets('favori : le cœur de la carte ajoute aux favoris', (
      tester,
    ) async {
      final app = await pumpApp(tester, handler: handler, size: _tall);
      await tester.tap(find.text('J’aime').first);
      await tester.pumpAndSettle();

      expect(
        app.api.calls.any(
          (c) =>
              c.path.startsWith('/marketplace/favorites') && c.method != 'GET',
        ),
        isTrue,
      );
    });

    testWidgets('partager : copie le lien public et le confirme', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpApp(tester, handler: handler, size: _tall);

      await tester.tap(find.text('Partager').first);
      await tester.pump();

      expect(copied, endsWith('/listings/${Fixtures.listingRef}'));
      expect(find.text('Lien de l’annonce copié'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('carrousel : trois annonces à la une, points de navigation', (
      tester,
    ) async {
      await pumpApp(
        tester,
        handler: (call) => call.path == '/marketplace/listings'
            ? Fixtures.listingsPage([
                Fixtures.listing(),
                Fixtures.listing(ref: 't4w6y8z2c5hd', title: 'Loft vue Saône'),
                Fixtures.listing(ref: 'k3m5n7p9q2rs', title: 'Maison du lac'),
                Fixtures.listing(
                  ref: 'h2j4k6m8n3pq',
                  title: 'Duplex Croix-Rousse',
                ),
              ])
            : handler(call),
      );

      expect(find.bySemanticsLabel('Annonce 3'), findsOneWidget);
      expect(find.bySemanticsLabel('Annonce 4'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Annonce 2'));
      await tester.pumpAndSettle();
      expect(find.text('Loft vue Saône'), findsWidgets);
    });
  });
}

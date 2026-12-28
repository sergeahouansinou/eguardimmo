import 'dart:ui' show Tristate;

import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/tab_bar/shell_tab_bar.dart';
import 'package:eguardimmo/features/sebook/models/listing_enums.dart';
import 'package:eguardimmo/features/sebook/widgets/home/home_style.dart';
import 'package:eguardimmo/features/sebook/widgets/map/map_pin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/map_fixtures.dart';

const _tall = Size(390, 1800);

Object? _market(RecordedCall call) {
  if (call.path == '/marketplace/listings') {
    return Fixtures.listingsPage([
      Fixtures.listing(
        extra: {
          'published_at': DateTime.now()
              .subtract(const Duration(days: 1))
              .toUtc()
              .toIso8601String(),
        },
      ),
      Fixtures.listing(
        ref: 't4w6y8z2c5hd',
        title: 'Loft vue Saône',
        kind: 'long_term',
      ),
    ]);
  }
  if (call.path == '/marketplace/videos') return Fixtures.page([]);
  if (call.path == '/marketplace/listings/map') {
    return MapFixtures.page([MapFixtures.pin()]);
  }
  if (call.path == '/marketplace/places') {
    return Fixtures.places([Fixtures.place()]);
  }
  if (call.path == '/marketplace/favorites') return Fixtures.page([]);
  return null;
}

Finder _tab(String label) =>
    find.descendant(of: find.byType(ShellTabBar), matching: find.text(label));

void main() {
  group('barre flottante', () {
    testWidgets('chaque onglet ouvre son écran, l’onglet courant est annoncé', (
      tester,
    ) async {
      final app = await pumpApp(tester, handler: _market, size: _tall);
      final accueil = find.descendant(
        of: find.byType(ShellTabBar),
        matching: find.bySemanticsLabel('Accueil'),
      );
      final node = tester.getSemantics(accueil);
      expect(node.label, 'Accueil');
      expect(node.flagsCollection.isSelected, Tristate.isTrue);
      expect(node.flagsCollection.isButton, isTrue);

      for (final (label, route) in [
        ('Annonces', RouteName.listings),
        ('Vidéos', RouteName.videos),
        ('Explorer', RouteName.map),
        ('Compte', RouteName.account),
        ('Accueil', RouteName.explore),
      ]) {
        await tester.tap(_tab(label));
        await tester.pumpAndSettle();
        expect(app.router.current, AppLocation(route));
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('liens profonds vers les nouveaux onglets', (tester) async {
      for (final route in [
        RouteName.listings,
        RouteName.videos,
        RouteName.map,
      ]) {
        final app = await pumpApp(
          tester,
          handler: _market,
          location: route,
          size: _tall,
        );
        expect(app.router.stack, [AppLocation(route)]);
        expect(find.byType(ShellTabBar), findsOneWidget);
      }
    });

    testWidgets('Séjours et Messages restent dans la coquille', (tester) async {
      final app = await pumpApp(tester, handler: _market, size: _tall);
      await tester.tap(_tab('Compte'));
      await tester.pumpAndSettle();

      app.router.go(RouteName.stays);
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.stays));
      expect(find.byType(ShellTabBar), findsOneWidget);

      app.router.go(RouteName.account);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Messages').last);
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.messages));
      expect(find.byType(ShellTabBar), findsOneWidget);
    });
  });

  group('Annonces', () {
    testWidgets('titre chiffré, liste compacte puis grandes cartes', (
      tester,
    ) async {
      await pumpApp(
        tester,
        handler: _market,
        location: RouteName.listings,
        size: _tall,
      );

      expect(
        find.textContaining('2 annonces vivantes', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Loft vue Saône'), findsOneWidget);
      expect(find.text('Nouveau'), findsOneWidget);
      expect(find.byTooltip('Visiter'), findsNWidgets(2));

      await tester.tap(find.byTooltip('Afficher en cartes'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Visiter'), findsNothing);
      expect(find.byTooltip('Voir les détails'), findsWidgets);
    });

    testWidgets('titre et type de bien sur une ligne, pin d’adresse', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        handler: _market,
        location: RouteName.listings,
        size: _tall,
      );

      expect(find.text('Toutes les villes'), findsNothing);
      expect(find.text('Toute durée'), findsOneWidget);
      expect(find.text('2 affichées'), findsOneWidget);
      expect(find.byIcon(HomeIcons.pin), findsWidgets);

      await tester.tap(find.byTooltip('Type de bien'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appartement').last);
      await tester.pumpAndSettle();
      expect(
        app.api.calls
            .where((c) => c.path == '/marketplace/listings')
            .last
            .query,
        containsPair('category', ListingCategory.apartment.wire),
      );
      expect(find.text('Appartement'), findsWidgets);
    });

    testWidgets('le filtre de durée interroge le serveur et se retire', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        handler: _market,
        location: RouteName.listings,
        size: _tall,
      );

      await tester.tap(find.byTooltip('Durée'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Longue durée').last);
      await tester.pumpAndSettle();
      expect(
        app.api.calls
            .where((c) => c.path == '/marketplace/listings')
            .last
            .query,
        containsPair('kind', 'long_term'),
      );

      await tester.tap(find.byTooltip('Durée'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toute durée').last);
      await tester.pumpAndSettle();
      expect(
        app.api.calls
            .where((c) => c.path == '/marketplace/listings')
            .last
            .query,
        isNot(contains('kind')),
      );
    });

    testWidgets('« Visiter » déconnecté mène à la connexion', (tester) async {
      final app = await pumpApp(
        tester,
        handler: _market,
        location: RouteName.listings,
        signedIn: false,
        size: _tall,
      );
      await tester.tap(find.byTooltip('Visiter').first);
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.login));
    });

    testWidgets('aucune annonce : message dédié', (tester) async {
      await pumpApp(
        tester,
        handler: (call) => call.path == '/marketplace/listings'
            ? Fixtures.listingsPage([])
            : _market(call),
        location: RouteName.listings,
      );
      expect(find.text('Aucune annonce'), findsOneWidget);
    });

    testWidgets('320 px, texte agrandi : aucun débordement', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(
        tester,
        handler: _market,
        location: RouteName.listings,
        size: const Size(320, 900),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Vidéos', () {
    testWidgets('aucun contenu fictif : état vide explicite', (tester) async {
      await pumpApp(tester, handler: _market, location: RouteName.videos);
      expect(find.text('Aucune vidéo pour le moment'), findsOneWidget);
    });
  });

  group('Explorer', () {
    testWidgets('l’onglet affiche la carte et sa recherche de lieu', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        handler: _market,
        location: RouteName.map,
        size: _tall,
      );
      await tester.pumpAndSettle();

      expect(find.byType(MapPinView), findsNWidgets(1));
      expect(find.text('1 bien dans la zone'), findsOneWidget);
      expect(
        find.text('Rechercher une ville ou un code postal…'),
        findsOneWidget,
      );
      expect(
        app.api.calls.where((c) => c.path == '/marketplace/listings/map'),
        hasLength(1),
      );
    });
  });

  group('cloche', () {
    testWidgets('présente sur chaque onglet voyageur', (tester) async {
      for (final route in [
        RouteName.explore,
        RouteName.listings,
        RouteName.videos,
        RouteName.map,
        RouteName.account,
      ]) {
        await pumpApp(tester, handler: _market, location: route, size: _tall);
        expect(find.byTooltip('Notifications'), findsOneWidget, reason: route);
      }
    });
  });
}

import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/widgets/tab_bar/shell_tab_bar.dart';
import 'package:eguardimmo/features/sebook/widgets/home/listing_actions_sheet.dart';
import 'package:flutter/material.dart';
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
const _debounce = Duration(milliseconds: 400);

void main() {
  testWidgets(
    'affiche les annonces issues de l’API et la barre de navigation',
    (tester) async {
      await pumpApp(tester, handler: _explore, size: _tall);

      expect(find.text('Studio lumineux, Presqu’île'), findsWidgets);
      expect(find.text('Loft vue Saône'), findsOneWidget);
      for (final label in [
        'Accueil',
        'Annonces',
        'Vidéos',
        'Explorer',
        'Compte',
      ]) {
        expect(
          find.descendant(
            of: find.byType(ShellTabBar),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }
      expect(find.byType(NavigationBar), findsOneWidget);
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
      expect(find.text('JM'), findsNothing);
      expect(find.text('3'), findsOneWidget);
      expect(find.byTooltip('Changer de profil'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsOneWidget);
    });

    testWidgets('déconnecté : icône « Se connecter » et cloche', (
      tester,
    ) async {
      final app = await pumpApp(tester, handler: _explore, signedIn: false);

      expect(find.text('Se connecter'), findsNothing);
      expect(find.byTooltip('Changer de profil'), findsNothing);
      expect(find.byTooltip('Notifications'), findsOneWidget);
      await tester.tap(find.byTooltip('Se connecter'));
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

      await tester.tap(find.byTooltip('Catégorie'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Studio').last);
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
      await tester.tap(find.byTooltip('J’aime').first);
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

      await tester.tap(find.byTooltip('Partager').first);
      await tester.pump();

      expect(copied, endsWith('/listings/${Fixtures.listingRef}'));
      expect(find.text('Lien de l’annonce copié'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('carte : ancienneté, lieu et nombre de favoris', (
      tester,
    ) async {
      await pumpApp(
        tester,
        size: _tall,
        handler: (call) => call.path == '/marketplace/listings'
            ? Fixtures.listingsPage([
                Fixtures.listing(
                  extra: {
                    'published_at': DateTime.now()
                        .subtract(const Duration(hours: 3, minutes: 5))
                        .toUtc()
                        .toIso8601String(),
                    'favorites_count': 12,
                  },
                ),
              ])
            : handler(call),
      );

      expect(find.text('3 h ·'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('filtres : la feuille transmet le choix au serveur', (
      tester,
    ) async {
      final app = await pumpApp(tester, handler: handler, size: _tall);

      await tester.tap(find.bySemanticsLabel('Filtrer les annonces'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les annonces'), findsOneWidget);

      await tester.tap(find.text('Longue durée'));
      await tester.tap(find.text('Wi-Fi'));
      await tester.tap(find.byTooltip('Trier par'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prix croissant').last);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Plus de personnes'));
      await tester.pump();
      await tester.tap(find.text('Afficher les annonces'));
      await tester.pumpAndSettle();

      final search = app.api.calls.lastWhere(
        (call) => call.path == '/marketplace/listings',
      );
      expect(search.query, containsPair('kind', 'long_term'));
      expect(search.query, containsPair('guests', 2));
      expect(search.query, containsPair('sort', 'price_asc'));
      expect(search.query, containsPair('amenities[]', ['wifi']));
      expect(find.text('4 filtres actifs'), findsOneWidget);
    });

    testWidgets(
      'filtres : recherche par titre et nombre d’annonces en direct',
      (tester) async {
        final app = await pumpApp(
          tester,
          handler: (call) => call.path == '/marketplace/listings/count'
              ? {
                  'data': {
                    'count': (call.query?.containsKey('q') ?? false) ? 1 : 6,
                  },
                }
              : handler(call),
          size: _tall,
        );
        await tester.tap(find.bySemanticsLabel('Filtrer les annonces'));
        await tester.pumpAndSettle();
        await tester.pump(_debounce);
        await tester.pumpAndSettle();
        expect(find.text('Afficher 6 annonces'), findsOneWidget);

        await tester.enterText(find.bySemanticsLabel('Recherche'), 'loft');
        await tester.pump(_debounce);
        await tester.pumpAndSettle();
        expect(find.text('Afficher 1 annonce'), findsOneWidget);
        final count = app.api.calls.lastWhere(
          (call) => call.path == '/marketplace/listings/count',
        );
        expect(count.query, containsPair('q', 'loft'));
        expect(count.query!.containsKey('sort'), isFalse);

        await tester.tap(find.text('Afficher 1 annonce'));
        await tester.pumpAndSettle();
        final search = app.api.calls.lastWhere(
          (call) => call.path == '/marketplace/listings',
        );
        expect(search.query, containsPair('q', 'loft'));
        expect(find.text('1 filtre actif'), findsOneWidget);
      },
    );

    testWidgets('filtres : aucune annonce correspondante bloque le bouton', (
      tester,
    ) async {
      await pumpApp(
        tester,
        handler: (call) => call.path == '/marketplace/listings/count'
            ? {
                'data': {'count': 0},
              }
            : handler(call),
        size: _tall,
      );
      await tester.tap(find.bySemanticsLabel('Filtrer les annonces'));
      await tester.pumpAndSettle();
      await tester.pump(_debounce);
      await tester.pumpAndSettle();
      expect(find.text('Aucune annonce'), findsOneWidget);
      await tester.tap(find.text('Aucune annonce'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les annonces'), findsOneWidget);
    });

    testWidgets('filtres à 320 px, texte à 200 % : aucun débordement', (
      tester,
    ) async {
      await pumpApp(
        tester,
        handler: handler,
        size: const Size(320, 700),
        textScale: 2,
      );
      await tester.tap(find.bySemanticsLabel('Filtrer les annonces'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les annonces'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('filtres : fourchette de prix incohérente bloque le bouton', (
      tester,
    ) async {
      final app = await pumpApp(tester, handler: handler, size: _tall);
      await tester.tap(find.bySemanticsLabel('Filtrer les annonces'));
      await tester.pumpAndSettle();
      final calls = app.api.calls.length;

      await tester.enterText(find.bySemanticsLabel('Prix minimum'), '900');
      await tester.enterText(find.bySemanticsLabel('Prix maximum'), '500');
      await tester.pump();

      expect(find.text('Corrigez la fourchette de prix'), findsOneWidget);
      expect(
        find.text('Le prix minimum doit être inférieur au prix maximum.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Corrigez la fourchette de prix'));
      await tester.pumpAndSettle();
      expect(app.api.calls.length, calls);
      expect(find.text('Filtrer les annonces'), findsOneWidget);
    });

    testWidgets('filtres : Réinitialiser remet les choix à zéro', (
      tester,
    ) async {
      await pumpApp(tester, handler: handler, size: _tall);
      await tester.tap(find.bySemanticsLabel('Filtrer les annonces'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Courte durée'));
      await tester.tap(find.text('Réinitialiser'));
      await tester.pump();
      await tester.tap(find.text('Afficher les annonces'));
      await tester.pumpAndSettle();

      expect(find.textContaining('filtre'), findsNothing);
    });

    testWidgets('⋯ : menu de l’annonce, détails, favori et partage', (
      tester,
    ) async {
      final app = await pumpApp(tester, handler: handler, size: _tall);
      await tester.tap(
        find.bySemanticsLabel('Plus d’options : Studio lumineux, Presqu’île'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demander une visite'), findsOneWidget);
      expect(
        find.text('Proposer un créneau à Agence Rhône Immo'),
        findsOneWidget,
      );
      expect(find.text('Courte durée'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(ListingActionsSheet),
          matching: find.text('Voir les détails'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        app.router.current,
        AppLocation(RouteName.listing, ListingArgs(Fixtures.listingRef)),
      );
    });

    testWidgets('⋯ déconnecté : « Ajouter aux favoris » mène à la connexion', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        handler: _explore,
        signedIn: false,
        size: _tall,
      );
      await tester.tap(
        find.bySemanticsLabel('Plus d’options : Studio lumineux, Presqu’île'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter aux favoris'));
      await tester.pumpAndSettle();

      expect(app.router.current, const AppLocation(RouteName.login));
    });

    testWidgets('« Voir plus » : prévient quand tout est affiché', (
      tester,
    ) async {
      await pumpApp(tester, handler: handler, size: _tall);
      await tester.tap(find.text('Voir plus'));
      await tester.pump();

      expect(find.text('Toutes les annonces sont affichées.'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets(
      'actions en icônes : J’aime et détails à gauche, partage à droite',
      (tester) async {
        await pumpApp(tester, size: _tall, handler: _explore);

        final like = tester.getCenter(find.byTooltip('J’aime').first);
        final details = tester.getCenter(
          find.byTooltip('Voir les détails').first,
        );
        final share = tester.getCenter(find.byTooltip('Partager').first);
        expect(find.text('Partager'), findsNothing);
        expect(like.dx, lessThan(details.dx));
        expect(details.dx, lessThan(share.dx));
        expect(share.dx, greaterThan(300));
        expect(like.dx, lessThan(60));
        expect(like.dy, share.dy);
      },
    );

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

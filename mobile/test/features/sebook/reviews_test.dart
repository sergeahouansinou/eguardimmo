import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/review_fixtures.dart';

const _ref = 'k3m7q9x2v8nb';
const _reviewsPath = '/marketplace/listings/$_ref/reviews';

FakeHandler _handler({
  Object? Function(RecordedCall)? reviews,
  Object? Function(RecordedCall)? mine,
  Object? Function(RecordedCall)? submit,
}) {
  return (call) {
    if (call.path == '/marketplace/listings/$_ref') {
      return {'data': Fixtures.listingDetail()};
    }
    if (call.path == '/marketplace/favorites') return Fixtures.page([]);
    if (call.path == '$_reviewsPath/mine') {
      return mine?.call(call) ??
          problem(404, 'review_not_found', 'Aucun avis.');
    }
    if (call.path == _reviewsPath && call.method == 'POST') {
      return submit?.call(call) ??
          {
            'data': ReviewFixtures.review(
              author: 'Koffi A.',
              rating: 4,
              verified: false,
              status: 'pending',
            ),
          };
    }
    if (call.path == _reviewsPath) {
      return reviews?.call(call) ??
          ReviewFixtures.page([
            ReviewFixtures.review(),
            ReviewFixtures.review(
              id: '0b4d3d6e-0000-4000-8000-000000000002',
              author: 'Karim B.',
              rating: 4,
              comment: 'Logement propre et lumineux.',
              verified: false,
            ),
          ]);
    }
    return null;
  };
}

Future<void> _openAllReviews(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Voir tous les avis'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Voir tous les avis'));
  await tester.pumpAndSettle();
}

Future<void> _openRatings(WidgetTester tester) async {
  await tester.ensureVisible(find.byTooltip('Filtrer les avis'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Filtrer les avis'));
  await tester.pumpAndSettle();
}

Future<void> _pickRating(WidgetTester tester, String label) async {
  await _openRatings(tester);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  const location = '/annonces/$_ref';

  testWidgets('fiche : note moyenne et deux avis, lien vers la liste', (
    tester,
  ) async {
    final app = await pumpApp(tester, handler: _handler(), location: location);
    await tester.scrollUntilVisible(
      find.text('Avis clients'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('4,4'), findsOneWidget);
    expect(find.text('(8)'), findsOneWidget);
    expect(find.text('Marie L.'), findsOneWidget);
    expect(find.text('Séjour vérifié'), findsOneWidget);

    final call = app.api.calls.firstWhere((c) => c.path == _reviewsPath);
    expect(call.query!['per_page'], 2);
    expect(call.authenticated, isTrue);

    await _openAllReviews(tester);
    expect(app.router.current.name, RouteName.listingReviews);
  });

  testWidgets('fiche sans avis : invitation à en laisser un', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(
        reviews: (_) => ReviewFixtures.page(
          [],
          average: null,
          count: 0,
          distribution: const {'5': 0, '4': 0, '3': 0, '2': 0, '1': 0},
        ),
      ),
      location: location,
    );
    await tester.scrollUntilVisible(
      find.text('Aucun avis pour le moment.'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Laisser un avis'), findsOneWidget);
  });

  testWidgets('fiche : avis indisponibles, message et reprise', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(
        reviews: (_) => problem(500, 'server_error', 'Service indisponible.'),
      ),
      location: location,
    );
    await tester.scrollUntilVisible(
      find.text('Service indisponible.'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Réessayer'), findsOneWidget);
  });

  group('liste des avis', () {
    Future<Harness> open(WidgetTester tester, {FakeHandler? handler}) async {
      final app = await pumpApp(
        tester,
        handler: handler ?? _handler(),
        location: location,
      );
      await _openAllReviews(tester);
      return app;
    }

    testWidgets('note, répartition, filtres avec compteurs et avis', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Avis clients'), findsOneWidget);
      expect(find.text('8 avis'), findsOneWidget);
      expect(find.text('Tous (8)'), findsOneWidget);
      await _openRatings(tester);
      expect(find.text('5 étoiles (4)'), findsOneWidget);
      expect(find.text('4 étoiles (3)'), findsOneWidget);
      expect(find.text('3 et moins (1)'), findsOneWidget);
      await tester.tap(find.text('Tous (8)').last);
      await tester.pumpAndSettle();
      expect(find.text('Plus récents'), findsOneWidget);
      expect(find.text('Mieux notés'), findsOneWidget);
      expect(find.text('Karim B.'), findsOneWidget);
      expect(find.text('Laisser un avis'), findsOneWidget);
    });

    testWidgets('filtre et tri interrogent le serveur', (tester) async {
      final app = await open(tester);
      await _pickRating(tester, '5 étoiles (4)');
      await tester.pumpAndSettle();
      expect(app.api.calls.last.query!['rating'], 5);

      await _pickRating(tester, '3 et moins (1)');
      await tester.pumpAndSettle();
      expect(app.api.calls.last.query!['rating'], 3);

      await tester.tap(find.text('Mieux notés'));
      await tester.pumpAndSettle();
      expect(app.api.calls.last.query!['sort'], 'top');
      expect(app.api.calls.last.query!['rating'], 3);

      await _pickRating(tester, 'Tous (8)');
      await tester.pumpAndSettle();
      expect(app.api.calls.last.query!.containsKey('rating'), isFalse);
    });

    testWidgets('filtre sans résultat : message dédié', (tester) async {
      await open(
        tester,
        handler: _handler(
          reviews: (call) => call.query!['rating'] == null
              ? ReviewFixtures.page([ReviewFixtures.review()])
              : ReviewFixtures.page([]),
        ),
      );
      await _pickRating(tester, '5 étoiles (4)');
      await tester.pumpAndSettle();
      expect(find.text('Aucun avis pour le moment'), findsOneWidget);
      expect(
        find.text('Aucun avis ne correspond à ce filtre.'),
        findsOneWidget,
      );
    });

    testWidgets('pages suivantes : le curseur est renvoyé en fin de liste', (
      tester,
    ) async {
      final items = [
        for (var i = 0; i < 12; i++)
          ReviewFixtures.review(
            id: '0b4d3d6e-0000-4000-8000-0000000001${i.toString().padLeft(2, '0')}',
            author: 'Voyageur $i',
          ),
      ];
      final app = await open(
        tester,
        handler: _handler(
          reviews: (call) => call.query!['cursor'] == null
              ? ReviewFixtures.page(items, next: 'abc123')
              : ReviewFixtures.page([
                  ReviewFixtures.review(
                    id: '0b4d3d6e-0000-4000-8000-000000000999',
                    author: 'Dernier avis',
                  ),
                ]),
        ),
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      final calls = app.api.calls.where((c) => c.path == _reviewsPath);
      expect(calls.last.query!['cursor'], 'abc123');
      expect(find.text('Dernier avis'), findsOneWidget);
    });

    testWidgets('320 px, texte à 200 % : aucun débordement', (tester) async {
      await pumpApp(
        tester,
        handler: _handler(),
        location: location,
        size: const Size(320, 640),
        textScale: 2,
      );
      await _openAllReviews(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('laisser un avis', () {
    Future<Harness> open(
      WidgetTester tester, {
      bool signedIn = true,
      FakeHandler? handler,
    }) async {
      final app = await pumpApp(
        tester,
        handler: handler ?? _handler(),
        location: location,
        signedIn: signedIn,
      );
      await _openAllReviews(tester);
      return app;
    }

    testWidgets('déconnecté : mène à la connexion, rien n’est envoyé', (
      tester,
    ) async {
      final app = await open(tester, signedIn: false);
      await tester.tap(find.text('Laisser un avis'));
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.login));
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('sans note : message et aucun envoi', (tester) async {
      final app = await open(tester);
      await tester.tap(find.text('Laisser un avis'));
      await tester.pumpAndSettle();
      expect(find.text('Votre note *'), findsOneWidget);

      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      expect(find.text('Choisissez une note de 1 à 5.'), findsOneWidget);
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('note et commentaire envoyés, avis en modération affiché', (
      tester,
    ) async {
      final app = await open(tester);
      await tester.tap(find.text('Laisser un avis'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('4 sur 5'));
      await tester.pumpAndSettle();
      expect(find.text('Bon'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '  Très bien  ');
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();

      final post = app.api.calls.singleWhere((c) => c.method == 'POST');
      expect(post.path, _reviewsPath);
      expect(post.body, {'rating': 4, 'comment': 'Très bien'});
      expect(find.text('Avis envoyé avec succès'), findsOneWidget);
      expect(find.text('Avis envoyé'), findsOneWidget);
      expect(find.text('En attente de modération'), findsOneWidget);
    });

    testWidgets('avis déjà déposé : bouton désactivé, aucune feuille', (
      tester,
    ) async {
      await open(
        tester,
        handler: _handler(
          mine: (_) => {
            'data': ReviewFixtures.review(
              author: 'Koffi A.',
              status: 'pending',
              verified: false,
            ),
          },
        ),
      );
      expect(find.text('Avis envoyé'), findsOneWidget);
      expect(find.text('En attente de modération'), findsOneWidget);
      await tester.tap(find.text('Avis envoyé'));
      await tester.pumpAndSettle();
      expect(find.text('Votre note *'), findsNothing);
    });

    testWidgets('refus du serveur : message affiché dans la feuille', (
      tester,
    ) async {
      await open(
        tester,
        handler: _handler(
          submit: (_) => problem(
            409,
            'review_already_submitted',
            'Vous avez déjà donné votre avis sur cette annonce.',
          ),
        ),
      );
      await tester.tap(find.text('Laisser un avis'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('5 sur 5'));
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Vous avez déjà donné votre avis sur cette annonce.'),
        findsOneWidget,
      );
      expect(find.text('Votre note *'), findsOneWidget);
    });
  });
}

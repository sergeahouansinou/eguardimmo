import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/auth/viewmodels/session_viewmodel.dart';
import 'package:eguardimmo/features/sebook/screens/agency_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/agency_public_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/review_fixtures.dart';

const _ref = AgencyPublicFixtures.ref;
const _base = '/marketplace/agencies/$_ref';
const _location = '/agences/$_ref';
const _tall = Size(390, 1800);

FakeHandler _handler({
  Map<String, Object?>? detail,
  Object? Function(RecordedCall call)? onListings,
  Object? Function(RecordedCall call)? onReport,
}) {
  return (call) {
    if (call.path == _base) {
      return detail ?? AgencyPublicFixtures.detail();
    }
    if (call.path == '$_base/listings') {
      return onListings?.call(call) ??
          Fixtures.listingsPage([
            Fixtures.listing(
              ref: 'k3m7q9x2v8nb',
              title: 'Studio lumineux, Presqu’île',
            ),
            Fixtures.listing(
              ref: 't4w6y8z2c5hd',
              title: 'Loft vue Saône',
              kind: 'long_term',
              priceMinor: 82000,
            ),
          ]);
    }
    if (call.path == '$_base/reviews') {
      return ReviewFixtures.page(
        [ReviewFixtures.review()],
        average: 4.6,
        count: 18,
      );
    }
    if (call.path == '$_base/reports') {
      return onReport?.call(call) ??
          {
            'data': {
              'id': '0b4d3d6e-0000-4000-8000-0000000000aa',
              'target': 'agency',
              'reason': 'scam',
              'created_at': '2026-12-21T10:00:00+00:00',
            },
          };
    }
    if (call.path == '/marketplace/favorites') return Fixtures.page([]);
    return null;
  };
}

void _mockClipboard(WidgetTester tester, void Function(String) onCopy) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        onCopy((call.arguments as Map)['text'] as String);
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
}

Future<void> _pickReason(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Motif du signalement'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('fiche : identité, badges, chiffres et informations légales', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: _location,
      size: _tall,
    );
    expect(find.text('Agence'), findsOneWidget);
    expect(find.text('Agence Rhône Immo'), findsOneWidget);
    expect(find.text('12 rue des Lilas, 69002 Lyon'), findsOneWidget);
    expect(find.text('Agence vérifiée'), findsOneWidget);
    expect(find.text('Membre depuis le 4 mars 2024'), findsOneWidget);
    expect(find.text('annonces'), findsOneWidget);
    expect(find.text('4,6'), findsOneWidget);
    expect(find.text('18 avis'), findsOneWidget);
    expect(find.text('en courte durée'), findsOneWidget);
    expect(find.text('Informations légales'), findsOneWidget);
    expect(find.text('Rhône Immo SAS'), findsOneWidget);
    expect(find.text('812 345 678'), findsOneWidget);
    expect(find.text('CPI 6901 2020 000 045 678'), findsOneWidget);
    expect(find.text('Appeler'), findsOneWidget);
    expect(find.text('Écrire'), findsOneWidget);
  });

  testWidgets('sans coordonnées ni données légales : rien d’inventé', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: _handler(
        detail: AgencyPublicFixtures.detail(
          phone: null,
          email: null,
          legalName: null,
          siren: null,
          card: null,
          rating: null,
          memberSince: null,
          verified: false,
        ),
      ),
      location: _location,
      size: _tall,
    );
    expect(find.text('Appeler'), findsNothing);
    expect(find.text('Écrire'), findsNothing);
    expect(find.text('Informations légales'), findsNothing);
    expect(find.text('aucun avis'), findsOneWidget);
    expect(find.text('Agence vérifiée'), findsNothing);
    expect(find.textContaining('Membre depuis'), findsNothing);
  });

  testWidgets('« Appeler » compose le numéro', (tester) async {
    final phones = FakePhoneLauncher();
    await pumpApp(
      tester,
      handler: _handler(),
      location: _location,
      size: _tall,
      phones: phones,
    );

    await tester.tap(find.text('Appeler'));
    await tester.pumpAndSettle();
    expect(phones.called, ['+33 4 78 00 00 00']);
    expect(find.textContaining('Numéro copié'), findsNothing);
  });

  testWidgets('« Appeler » sans téléphonie : copie le numéro et l’annonce', (
    tester,
  ) async {
    final copied = <String>[];
    _mockClipboard(tester, copied.add);
    await pumpApp(
      tester,
      handler: _handler(),
      location: _location,
      size: _tall,
      phones: FakePhoneLauncher(opens: false),
    );
    await tester.tap(find.text('Appeler'));
    await tester.pumpAndSettle();
    expect(copied, ['+33 4 78 00 00 00']);
    expect(find.text('Numéro copié : +33 4 78 00 00 00'), findsOneWidget);
  });

  testWidgets('« Écrire » ouvre l’application de messagerie', (tester) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: _location,
      size: _tall,
    );
    await tester.tap(find.text('Écrire'));
    await tester.pumpAndSettle();
    expect(app.opener.opened.single.scheme, 'mailto');
    expect(app.opener.opened.single.path, 'contact@rhone-immo.fr');
  });

  testWidgets('annonces par onglet : requête filtrée par durée', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: _location,
      size: _tall,
    );
    expect(find.text('Studio lumineux, Presqu’île'), findsOneWidget);
    expect(find.text('Loft vue Saône'), findsOneWidget);

    await tester.tap(find.text('Longue durée').first);
    await tester.pumpAndSettle();
    var listings = app.api.calls.where((c) => c.path == '$_base/listings');
    expect(listings.last.query, containsPair('kind', 'long_term'));

    await tester.tap(find.text('Courte durée').first);
    await tester.pumpAndSettle();
    listings = app.api.calls.where((c) => c.path == '$_base/listings');
    expect(listings.last.query, containsPair('kind', 'short_stay'));

    await tester.tap(find.text('Toutes'));
    await tester.pumpAndSettle();
    expect(
      app.api.calls
          .where((c) => c.path == '$_base/listings')
          .where((c) => !(c.query?.containsKey('kind') ?? false)),
      isNotEmpty,
    );
  });

  testWidgets('aucune annonce : message centré', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(onListings: (_) => Fixtures.listingsPage([])),
      location: _location,
      size: _tall,
    );
    expect(find.text('Aucune annonce trouvée'), findsOneWidget);
  });

  testWidgets('annonces en échec : message et reprise', (tester) async {
    var failing = true;
    await pumpApp(
      tester,
      handler: _handler(
        onListings: (_) => failing
            ? problem(500, 'server_error', 'Service indisponible.')
            : Fixtures.listingsPage([Fixtures.listing()]),
      ),
      location: _location,
      size: _tall,
    );
    expect(find.text('Annonces indisponibles'), findsOneWidget);
    failing = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Studio lumineux, Presqu’île'), findsOneWidget);
  });

  testWidgets('la note ouvre les avis de l’agence, sans « Laisser un avis »', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: _location,
      size: _tall,
    );
    await tester.tap(find.text('18 avis'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyReviews);
    expect(find.text('Avis clients'), findsOneWidget);
    expect(find.text('Laisser un avis'), findsNothing);
    expect(app.api.calls.where((c) => c.path == '$_base/reviews'), isNotEmpty);
  });

  testWidgets('signalement : envoi pour l’agence, sans choix d’objet', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: _location,
      size: _tall,
    );
    tester.element(find.byType(AgencyScreen)).read<SessionViewModel>();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Signaler cette agence').first);
    await tester.pumpAndSettle();
    expect(find.text('Cette agence'), findsNothing);
    await _pickReason(tester, 'Arnaque ou escroquerie');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Envoyer'));
    await tester.pumpAndSettle();
    final call = app.api.calls.lastWhere((c) => c.path == '$_base/reports');
    expect(call.body, {'target': 'agency', 'reason': 'scam'});
  });

  testWidgets('signalement déconnecté : mène à la connexion', (tester) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: _location,
      size: _tall,
      signedIn: false,
    );
    await tester.tap(find.bySemanticsLabel('Signaler cette agence').first);
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.login);
    expect(app.api.calls.where((c) => c.path == '$_base/reports'), isEmpty);
  });

  testWidgets('fiche introuvable : message et reprise', (tester) async {
    await pumpApp(
      tester,
      handler: (call) => call.path == _base
          ? problem(404, 'agency_not_found', 'Agence introuvable.')
          : _handler()(call),
      location: _location,
      size: _tall,
    );
    expect(find.text('Agence introuvable.'), findsOneWidget);
  });

  testWidgets('référence mal formée : écran d’erreur de route', (tester) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: '/agences/ABC',
    );
    expect(app.router.current.name, isNot(RouteName.agency));
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: _location,
      size: const Size(320, 1800),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Agence Rhône Immo'), findsOneWidget);
  });
}

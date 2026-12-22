import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/reservations/models/last_traveler.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'support/reservations_api.dart';
import 'support/reservations_harness.dart';
import 'support/reservations_text.dart';

Future<(Harness, ReservationsApi)> openForm(
  WidgetTester tester, {
  ReservationsApi? server,
  Size size = const Size(390, 2600),
  double textScale = 1,
}) => openReservations(
  tester,
  server: server,
  route: RouteName.agencyReservationNew,
  size: size,
  textScale: textScale,
);

Finder field(int index) => find.byType(TextField).at(index);

Future<void> typeInto(WidgetTester tester, int index, String text) async {
  await tester.enterText(field(index), text);
  await tester.pump();
}

Future<void> fillTraveler(WidgetTester tester) async {
  await typeInto(tester, 0, 'Aïcha');
  await typeInto(tester, 1, 'Bamba');
  await typeInto(tester, 2, 'aicha.bamba@example.com');
}

Future<void> settleQuote(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

Future<void> weekend(WidgetTester tester) async {
  await tapText(tester, 'Ce week-end');
  await settleQuote(tester);
}

Future<void> submit(WidgetTester tester) async {
  await tapText(tester, 'Créer la réservation');
}

List<RecordedCall> quotes(ReservationsApi api) =>
    api.writesTo('/bookings/quote');

List<RecordedCall> creations(ReservationsApi api) => [
  for (final call in api.writes)
    if (call.path.endsWith('/bookings')) call,
];

void main() {
  setUp(LastTravelerMemory.forget);

  testWidgets('la saisie montre hébergements, voyageur et séjour', (
    tester,
  ) async {
    final (_, api) = await openForm(tester);
    expect(find.text('Nouvelle réservation'), findsOneWidget);
    expect(find.text('Dernier voyageur'), findsOneWidget);
    expect(find.text('Coller'), findsOneWidget);
    expect(find.text('Ce week-end'), findsOneWidget);
    expect(find.text('Studio meublé Boissy'), findsOneWidget);
    expect(find.text('Studio Carrières-sous-Poissy'), findsOneWidget);
    expect(find.text('Résidence Les Palmiers · A12'), findsOneWidget);
    expect(find.text('Appartement meublé Vincennes'), findsNothing);
    expect(find.text('90\u00a0€ / nuit'), findsOneWidget);
    expect(find.text('Boissy-Saint-Léger · 2 voyageurs max.'), findsOneWidget);
    expect(find.text('Nombre de voyageurs'), findsOneWidget);
    expect(find.text('Maximum 2 pour cet hébergement'), findsOneWidget);
    expect(find.text('voyageur@exemple.fr'), findsOneWidget);
    expect(find.text('Ajouter des détails · 2 champs facultatifs'), findsOne);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Créer la réservation'), findsOneWidget);
    expect(
      api.reads.any(
        (c) =>
            c.path.endsWith('/listings') && c.query?['status'] == 'published',
      ),
      isTrue,
    );
    expect(tester.widget<TextField>(field(3)).controller?.text, '90');
  });

  testWidgets('choisir un autre hébergement reprend son prix et sa capacité', (
    tester,
  ) async {
    await openForm(tester);
    await tapText(tester, 'Résidence Les Palmiers · A12');
    expect(tester.widget<TextField>(field(3)).controller?.text, '150');
    expect(find.text('Maximum 4 pour cet hébergement'), findsOneWidget);
    await tester.tap(find.byTooltip('Un voyageur de plus'));
    await tester.pump();
    await tester.tap(find.byTooltip('Un voyageur de plus'));
    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);
    await tapText(tester, 'Studio Carrières-sous-Poissy');
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Maximum 2 pour cet hébergement'), findsOneWidget);
  });

  testWidgets('le nombre de voyageurs reste dans les bornes', (tester) async {
    await openForm(tester);
    await tester.tap(find.byTooltip('Un voyageur de moins'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byTooltip('Un voyageur de moins'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byTooltip('Un voyageur de plus'));
    await tester.pump();
    await tester.tap(find.byTooltip('Un voyageur de plus'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('créer sans rien saisir liste ce qu’il manque et n’envoie rien', (
    tester,
  ) async {
    final (_, api) = await openForm(tester);
    await submit(tester);
    expect(
      find.text('Renseignez le prénom, le nom et une adresse e-mail valide.'),
      findsOneWidget,
    );
    expect(api.writes, isEmpty);
  });

  testWidgets('des dates manquantes sont signalées avant l’envoi', (
    tester,
  ) async {
    final (_, api) = await openForm(tester);
    await fillTraveler(tester);
    await submit(tester);
    expect(find.text('Choisissez la date d’arrivée.'), findsOneWidget);
    expect(api.writes, isEmpty);
  });

  testWidgets('Ce week-end remplit les dates et peut être annulé', (
    tester,
  ) async {
    await openForm(tester);
    await tapText(tester, 'Ce week-end');
    expect(find.text('27/11/2026'), findsOneWidget);
    expect(find.text('29/11/2026'), findsOneWidget);
    expect(find.text('Du vendredi au dimanche.'), findsOneWidget);
    await tapText(tester, 'Annuler');
    expect(find.text('27/11/2026'), findsNothing);
    expect(find.text('jj/mm/aaaa'), findsNWidgets(2));
  });

  testWidgets('le devis s’affiche avec ses frais et la politique', (
    tester,
  ) async {
    final (_, api) = await openForm(tester);
    await fillTraveler(tester);
    await weekend(tester);
    expect(quotes(api), isNotEmpty);
    expect(api.bodyOf(quotes(api).last), {
      'listing_ref': boissyRef,
      'check_in': '2026-11-27',
      'check_out': '2026-11-29',
      'guests': 2,
    });
    expect(find.text('Devis'), findsOneWidget);
    expect(find.text('2 nuits × ${eur(9000)}'), findsOneWidget);
    expect(find.text(eur(18000)), findsOneWidget);
    expect(find.text('Frais de service (8 %)'), findsOneWidget);
    expect(find.text(eur(1440)), findsOneWidget);
    expect(find.text('Total voyageur'), findsOneWidget);
    expect(find.text(eur(19440)), findsNWidgets(2));
    expect(
      find.text(
        'Annulation : politique modérée, remboursement intégral jusqu’à 5 '
        'jours avant l’arrivée.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('un prix négocié est envoyé au devis', (tester) async {
    final server = ReservationsApi()
      ..quote = reservationsFixture('quote_negotiated');
    final (_, api) = await openForm(tester, server: server);
    await weekend(tester);
    await typeInto(tester, 3, '120,50');
    await settleQuote(tester);
    expect(api.bodyOf(quotes(api).last)['nightly_price_minor'], 12050);
    expect(find.text(eur(26028)), findsNWidgets(2));
  });

  testWidgets(
    'des dates qui se chevauchent affichent la réservation en cause',
    (tester) async {
      final server = ReservationsApi()
        ..quote = reservationsFixture('quote_conflict');
      await openForm(tester, server: server);
      await weekend(tester);
      expect(
        find.text(
          'Ces dates chevauchent la réservation SB-2026-000094 sur cet hébergement.',
        ),
        findsOneWidget,
      );
      expect(find.text('Devis'), findsNothing);
    },
  );

  testWidgets('un devis refusé par le serveur affiche son message', (
    tester,
  ) async {
    final server = ReservationsApi();
    server.script['POST /bookings/quote'] = [
      reservationsProblem('problem_min_nights', 422),
    ];
    await openForm(tester, server: server);
    await weekend(tester);
    expect(
      find.text('Ce logement exige un nombre minimal de nuits.'),
      findsOneWidget,
    );
  });

  testWidgets('créer envoie la saisie avec une clé d’idempotence', (
    tester,
  ) async {
    final (app, api) = await openForm(tester);
    await fillTraveler(tester);
    await weekend(tester);
    await submit(tester);
    final posts = creations(api);
    expect(posts, hasLength(1));
    expect(api.bodyOf(posts.single), {
      'listing_ref': boissyRef,
      'check_in': '2026-11-27',
      'check_out': '2026-11-29',
      'guests': 2,
      'first_name': 'Aïcha',
      'last_name': 'Bamba',
      'email': 'aicha.bamba@example.com',
    });
    expect(posts.single.headers?['Idempotency-Key'], hasLength(36));
    expect(find.text('Réservation créée avec succès'), findsOneWidget);
    expect(find.text('Voir la réservation'), findsOneWidget);
    expect(find.text('Créer la réservation'), findsNothing);
    await tapText(tester, 'Voir la réservation');
    expect(app.router.current.name, RouteName.agencyReservation);
    expect(
      api.reads.any((c) => c.path.endsWith('/bookings/$createdId')),
      isTrue,
    );
  });

  testWidgets('téléphone et notes sont envoyés une fois les détails ouverts', (
    tester,
  ) async {
    final (_, api) = await openForm(tester);
    await tapText(tester, 'Ajouter des détails · 2 champs facultatifs');
    expect(find.text('06 12 34 56 78'), findsOneWidget);
    expect(
      find.text('Heure d’arrivée prévue, demande particulière…'),
      findsOneWidget,
    );
    await fillTraveler(tester);
    await typeInto(tester, 3, '06 12 34 56 78');
    await typeInto(tester, 5, 'Arrivée vers 18 h');
    await weekend(tester);
    await submit(tester);
    final body = api.bodyOf(creations(api).single);
    expect(body['phone'], '06 12 34 56 78');
    expect(body['notes'], 'Arrivée vers 18 h');
  });

  testWidgets(
    'un nouvel essai réutilise la clé, une saisie modifiée la change',
    (tester) async {
      final server = ReservationsApi();
      server.script['POST /bookings'] = [networkFailure(), networkFailure()];
      final (_, api) = await openForm(tester, server: server);
      await fillTraveler(tester);
      await weekend(tester);
      await submit(tester);
      await submit(tester);
      await typeInto(tester, 1, 'Bamba-Koné');
      await settleQuote(tester);
      await submit(tester);
      final keys = [
        for (final call in creations(api)) call.headers?['Idempotency-Key'],
      ];
      expect(keys, hasLength(3));
      expect(keys[0], keys[1]);
      expect(keys[2], isNot(keys[0]));
      expect(find.text('Voir la réservation'), findsOneWidget);
    },
  );

  testWidgets('un chevauchement à la création est expliqué', (tester) async {
    final server = ReservationsApi();
    server.script['POST /bookings'] = [
      reservationsProblem('problem_dates_unavailable', 409),
    ];
    await openForm(tester, server: server);
    await fillTraveler(tester);
    await weekend(tester);
    await submit(tester);
    expect(
      find.text(
        'Ces dates chevauchent la réservation SB-2026-000094 sur cet hébergement.',
      ),
      findsWidgets,
    );
    expect(find.text('Créer la réservation'), findsOneWidget);
  });

  testWidgets('les erreurs de champ du serveur sont rattachées aux champs', (
    tester,
  ) async {
    final server = ReservationsApi();
    server.script['POST /bookings'] = [
      reservationsProblem('problem_validation', 422),
    ];
    await openForm(tester, server: server);
    await fillTraveler(tester);
    await weekend(tester);
    await submit(tester);
    expect(find.text('Créer la réservation'), findsOneWidget);
    expect(
      find.text('Le champ e-mail doit être une adresse e-mail valide.'),
      findsWidgets,
    );
  });

  testWidgets('Dernier voyageur reprend la dernière saisie de la session', (
    tester,
  ) async {
    LastTravelerMemory.remember(
      agencyOrgId,
      const LastTraveler(
        firstName: 'Yanis',
        lastName: 'Traoré',
        email: 'yanis@example.com',
        phone: '',
        guests: 1,
      ),
    );
    await openForm(tester);
    await tapText(tester, 'Dernier voyageur');
    expect(tester.widget<TextField>(field(0)).controller?.text, 'Yanis');
    expect(tester.widget<TextField>(field(1)).controller?.text, 'Traoré');
    expect(
      tester.widget<TextField>(field(2)).controller?.text,
      'yanis@example.com',
    );
    expect(find.text('Coordonnées de Yanis reprises.'), findsOneWidget);
    await tapText(tester, 'Annuler');
    expect(tester.widget<TextField>(field(0)).controller?.text, '');
  });

  testWidgets('Dernier voyageur sans historique prévient', (tester) async {
    await openForm(tester);
    await tapText(tester, 'Dernier voyageur');
    expect(
      find.text(
        'Aucun voyageur récent : saisissez les coordonnées du voyageur.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Coller lit le presse-papiers et remplit voyageur et dates', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, Object?>{
              'text':
                  'Bonjour, Aïcha Bamba (aicha.bamba@example.com) du 27/11/2026 '
                  'au 29/11/2026 pour 2 personnes',
            }
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await openForm(tester);
    await tapText(tester, 'Coller');
    expect(
      tester.widget<TextField>(field(2)).controller?.text,
      'aicha.bamba@example.com',
    );
    expect(find.text('27/11/2026'), findsOneWidget);
    expect(find.text('29/11/2026'), findsOneWidget);
  });

  testWidgets('aucun hébergement réservable affiche l’état vide', (
    tester,
  ) async {
    await openForm(
      tester,
      server: ReservationsApi()..units = reservationsFixture('units_empty'),
    );
    expect(find.text('Aucun hébergement réservable'), findsOneWidget);
    expect(find.text('Créer la réservation'), findsNothing);
  });

  testWidgets('une liste d’hébergements en panne propose de réessayer', (
    tester,
  ) async {
    final server = ReservationsApi();
    server.script['GET /listings'] = [networkFailure()];
    await openForm(tester, server: server);
    expect(find.text('Réessayer'), findsOneWidget);
    await tapText(tester, 'Réessayer');
    expect(find.text('Studio meublé Boissy'), findsOneWidget);
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await openForm(tester, size: const Size(320, 3600), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Créer la réservation'), findsOneWidget);
  });
}

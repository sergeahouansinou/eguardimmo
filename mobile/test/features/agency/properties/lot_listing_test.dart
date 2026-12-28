import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_action_args.dart';
import 'package:eguardimmo/features/agency/properties/models/lot_args.dart';
import 'package:eguardimmo/features/agency/properties/widgets/lot_controls.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'lot_overflow.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

const _draft = '01a1ef81-6a00-7000-8000-0000000000a2';
const _published = '01a1ef81-6a00-7000-8000-0000000000a1';

Object? _listing(String name) => apiFixture('agency/visits/$name');

Future<(Harness, PropertiesApi)> _open(
  WidgetTester tester, {
  String listing = _draft,
  String fixture = 'listing_draft_complete',
  List<Object?> next = const [],
  String? property,
  String? unit,
  String? propertyName,
  PropertiesApi? server,
}) {
  final api = server ?? PropertiesApi();
  if (listing.isNotEmpty) {
    api.script['GET /listings/$listing'] = [_listing(fixture), ...next];
  }
  return openProperties(
    tester,
    route: RouteName.agencyListingActions,
    arguments: ListingActionsArgs(
      listingId: listing.isEmpty ? null : listing,
      unitId: unit,
      propertyId: property,
      propertyName: propertyName ?? 'Résidence Roy',
    ),
    server: api,
  );
}

Future<void> _tapSwitch(WidgetTester tester) async {
  await tester.tap(find.byType(LotSwitch));
  await tester.pumpAndSettle();
}

void main() {
  group('68 · gestion de l’annonce', () {
    testWidgets('brouillon complet : statut, aides et capacité', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Gestion de l’annonce'), findsWidgets);
      expect(find.text('Brouillon'), findsOneWidget);
      expect(find.text('Résidence Roy · Cotonou · Haie Vive'), findsOneWidget);
      expect(find.text('Prête à être publiée'), findsOneWidget);
      expect(find.text('Capacité d’accueil'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Modifier l’annonce'), findsOneWidget);
      expect(find.text('Assigner un locataire'), findsOneWidget);
      expect(find.text('Disponible après publication'), findsOneWidget);
      expect(find.text('Fermer'), findsOneWidget);
    });

    testWidgets('brouillon incomplet : publication refusée sans appel', (
      tester,
    ) async {
      final (app, _) = await _open(tester, fixture: 'listing_draft_incomplete');
      expect(
        find.text('Il manque : titre, prix, ville, capacité d’accueil'),
        findsOneWidget,
      );
      await _tapSwitch(tester);
      expect(
        find.text(
          'Publication impossible : il manque titre, prix, ville, capacité d’accueil.',
        ),
        findsOneWidget,
      );
      expect(writesOf(app), isEmpty);
    });

    testWidgets('publier envoie la version et recharge', (tester) async {
      final (app, _) = await _open(
        tester,
        next: [_listing('listing_published')],
      );
      await _tapSwitch(tester);
      final writes = writesOf(app);
      expect(writes, hasLength(1));
      expect(writes.single.method, 'POST');
      expect(writes.single.path, endsWith('/listings/$_draft/publish'));
      expect(bodyOf(writes.single), {'lock_version': 1});
      expect(find.text('Annonce publiée'), findsOneWidget);
      expect(find.text('Publiée'), findsOneWidget);
      expect(find.text('Visible dans la recherche publique'), findsOneWidget);
      expect(find.text('Copier le lien public'), findsOneWidget);
    });

    testWidgets('archiver une annonce publiée', (tester) async {
      final (app, _) = await _open(
        tester,
        listing: _published,
        fixture: 'listing_published',
        next: [_listing('listing_archived')],
      );
      expect(find.text('Publiée'), findsOneWidget);
      await _tapSwitch(tester);
      final writes = writesOf(app);
      expect(writes.single.path, endsWith('/listings/$_published/archive'));
      expect(bodyOf(writes.single), {'lock_version': 2});
      expect(
        find.text(
          'Annonce archivée : retirée de la recherche, les réservations en cours restent valables',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Archivée : republiez pour la remettre en recherche'),
        findsOneWidget,
      );
    });

    testWidgets('refus du serveur affiché sans perdre l’état', (tester) async {
      final (app, api) = await _open(tester);
      api.script['POST /listings/$_draft/publish'] = [
        apiProblem('agency/visits/problem_listing_stale', status: 409),
      ];
      await _tapSwitch(tester);
      expect(
        find.text(
          'Cette annonce a été modifiée entre-temps. Vérifiez sa dernière version puis recommencez.',
        ),
        findsOneWidget,
      );
      expect(find.text('Brouillon'), findsOneWidget);
      expect(writesOf(app), hasLength(1));
    });

    testWidgets('capacité : +1 envoie l’annonce avec sa version', (
      tester,
    ) async {
      final (app, api) = await _open(
        tester,
        next: [_listing('listing_draft_complete')],
      );
      api.script['PATCH /listings/$_draft'] = [
        _listing('listing_draft_complete'),
      ];
      await tester.tap(find.bySemanticsLabel('Plus de personnes'));
      await tester.pumpAndSettle();
      final patch = writesOf(app).single;
      expect(patch.method, 'PATCH');
      expect(patch.path, endsWith('/listings/$_draft'));
      final body = bodyOf(patch);
      expect(body['capacity'], 5);
      expect(body['lock_version'], 1);
    });

    testWidgets('partager : lien copié si publiée, refus sinon', (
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
      await _open(tester);
      await tester.tap(find.text('Partager l’annonce'));
      await tester.pumpAndSettle();
      expect(
        find.text('Publiez l’annonce pour obtenir un lien public'),
        findsOneWidget,
      );
      expect(copied, isNull);
    });

    testWidgets('partager une annonce publiée copie le lien', (tester) async {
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
      await _open(tester, listing: _published, fixture: 'listing_published');
      await tester.tap(find.text('Partager l’annonce'));
      await tester.pumpAndSettle();
      expect(find.text('Lien de l’annonce copié'), findsOneWidget);
      expect(copied, endsWith('/listings/abcdefghjkmn'));
    });

    testWidgets('lecture impossible : erreur puis reprise', (tester) async {
      final api = PropertiesApi();
      api.script['GET /listings/$_draft'] = [
        networkFailure(),
        _listing('listing_draft_complete'),
      ];
      await openProperties(
        tester,
        route: RouteName.agencyListingActions,
        arguments: const ListingActionsArgs(listingId: _draft),
        server: api,
      );
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Brouillon'), findsOneWidget);
    });

    testWidgets('lot sans annonce : création, liste et bail proposés', (
      tester,
    ) async {
      await _open(tester, listing: '', unit: unitA2, property: propertyRoy);
      expect(find.text('Aucune annonce liée à ce lot'), findsOneWidget);
      expect(find.text('Créer une annonce'), findsOneWidget);
      expect(find.text('Voir les annonces'), findsOneWidget);
      expect(find.text('Assigner un locataire'), findsOneWidget);
      expect(find.text('Brouillon'), findsNothing);
    });

    for (final (label, unit) in [
      ('sans annonce', unitA2),
      ('avec annonce', unitA1),
    ]) {
      testWidgets('« Assigner un locataire » reprend le lot $label', (
        tester,
      ) async {
        final (app, _) = await _open(tester, listing: '', unit: unit);
        await tapText(tester, 'Assigner un locataire');
        expect(app.router.current.name, RouteName.agencyLeaseForm);
        final args = app.router.current.arguments! as LeaseFormArgs;
        expect(args.unit?.id, unit);
        expect(args.unit?.reference, isNotEmpty);
        expect(args.unit?.propertyName, isNotEmpty);
      });
    }

    testWidgets('lot illisible : message et pas de bail sans lot', (
      tester,
    ) async {
      final api = PropertiesApi()
        ..script['GET /units/$unitA2'] = [networkFailure()];
      final (app, _) = await _open(
        tester,
        listing: '',
        unit: unitA2,
        server: api,
      );
      await tapText(tester, 'Assigner un locataire');
      expect(app.router.current.name, RouteName.agencyListingActions);
      expect(find.text('Aucune annonce liée à ce lot'), findsOneWidget);
    });

    testWidgets('« Créer une annonce » ouvre l’assistant sur le lot', (
      tester,
    ) async {
      final (app, _) = await _open(tester, listing: '', unit: unitA2);
      await tester.tap(find.text('Créer une annonce'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyPropertyWizard);
      expect(find.text('Édition'), findsOneWidget);
    });

    testWidgets('lot avec annonce : retrouvée par unit_id', (tester) async {
      final (app, _) = await _open(tester, listing: '', unit: unitA1);
      final lookup = app.api.calls.singleWhere(
        (call) =>
            call.path.endsWith('/listings') && call.query?['unit_id'] != null,
      );
      expect(lookup.query, containsPair('unit_id', unitA1));
      expect(find.text('Brouillon'), findsOneWidget);
      expect(find.textContaining('Résidence Roy'), findsOneWidget);
      expect(find.text('Modifier l’annonce'), findsOneWidget);
      expect(find.text('Aucune annonce liée à ce lot'), findsNothing);
    });

    testWidgets('« Modifier l’annonce » ouvre l’assistant d’édition', (
      tester,
    ) async {
      final (app, _) = await _open(tester, listing: '', unit: unitA1);
      await tester.tap(find.text('Modifier l’annonce'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyPropertyWizard);
      expect(find.text('Édition'), findsOneWidget);
    });

    testWidgets('bien à un seul lot : l’annonce de ce lot est ouverte', (
      tester,
    ) async {
      final one = {
        ...(propertiesFixture('units_roy')! as Map<String, Object?>),
        'data': [
          ((propertiesFixture('units_roy')! as Map<String, Object?>)['data']!
                  as List<Object?>)
              .first,
        ],
      };
      final api = PropertiesApi()..script['GET /units'] = [one, one];
      await _open(tester, listing: '', property: propertyRoy, server: api);
      expect(find.text('Brouillon'), findsOneWidget);
      expect(find.text('Choisissez le lot'), findsNothing);
    });

    testWidgets('bien de plusieurs lots : choix du lot puis son annonce', (
      tester,
    ) async {
      final (app, _) = await _open(tester, listing: '', property: propertyRoy);
      expect(find.text('Choisissez le lot'), findsOneWidget);
      expect(find.text('Aucune annonce liée à ce bien'), findsNothing);
      await tester.tap(find.text('A-1'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyListingActions);
      expect(find.text('Brouillon'), findsOneWidget);
      expect(find.text('Choisissez le lot'), findsNothing);
    });

    testWidgets('bien sans lot actif : ajout d’un lot proposé', (tester) async {
      await _open(tester, listing: '', property: propertyVilla);
      expect(find.text('Aucun lot actif dans ce bien'), findsOneWidget);
      expect(find.text('Ajouter un lot'), findsOneWidget);
      expect(find.text('Créer une annonce'), findsNothing);
    });

    testWidgets('recherche par lot en échec : message et reprise', (
      tester,
    ) async {
      final api = PropertiesApi()..script['GET /listings'] = [networkFailure()];
      await _open(tester, listing: '', unit: unitA1, server: api);
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Brouillon'), findsOneWidget);
    });

    testWidgets('arguments invalides : écran d’erreur', (tester) async {
      await openProperties(
        tester,
        route: RouteName.agencyListingActions,
        arguments: const ListingActionsArgs(listingId: 'pas-un-uuid'),
      );
      expect(find.text('Gestion de l’annonce'), findsNothing);
    });

    testWidgets('320 et 375 px, texte ×2 : aucun débordement', (tester) async {
      await expectNoOverflow(
        tester,
        server: () => PropertiesApi()
          ..script['GET /listings/$_draft'] = [
            _listing('listing_draft_incomplete'),
          ],
        route: RouteName.agencyListingActions,
        arguments: const ListingActionsArgs(
          listingId: _draft,
          propertyId: propertyRoy,
          propertyName: 'Résidence Roy',
        ),
      );
    });
  });

  group('68 · archivage du bien', () {
    testWidgets('bloqué tant que des lots actifs existent', (tester) async {
      final (app, _) = await _open(tester, listing: '', property: propertyRoy);
      expect(find.textContaining('Impossible : 3 lots actifs'), findsOneWidget);
      await tester.ensureVisible(find.text('Archiver le bien'));
      await tester.tap(find.text('Archiver le bien'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Archivage refusé', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Clôturez d’abord', findRichText: true),
        findsOneWidget,
      );
      expect(writesOf(app), isEmpty);
    });

    testWidgets('sans lot actif : confirmation puis archivage', (tester) async {
      final (app, _) = await _open(
        tester,
        listing: '',
        property: propertyVilla,
        propertyName: 'Villa Mer',
      );
      await tester.ensureVisible(find.text('Archiver le bien'));
      await tester.tap(find.text('Archiver le bien'));
      await tester.pumpAndSettle();
      expect(find.text('Attention'), findsOneWidget);
      await tester.tap(find.text('Non'));
      await tester.pumpAndSettle();
      expect(writesOf(app), isEmpty);
      await tester.tap(find.text('Archiver le bien'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui, archiver'));
      await tester.pumpAndSettle();
      final write = writesOf(app).single;
      expect(write.method, 'POST');
      expect(write.path, endsWith('/properties/$propertyVilla/archive'));
    });

    testWidgets('rôle comptable : zone critique absente', (tester) async {
      final api = PropertiesApi()..roles = 'agency/roles_accountant';
      await _open(tester, listing: '', property: propertyRoy, server: api);
      expect(find.text('Archiver le bien'), findsNothing);
      expect(find.text('Fermer'), findsOneWidget);
    });
  });
}

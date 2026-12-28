import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/visits/listings/models/listing_form_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'support/visits_api.dart';
import 'support/visits_harness.dart';

void main() {
  group('demandes du marché', () {
    testWidgets('liste les demandes avec statut et extrait', (tester) async {
      await openVisits(tester);
      await tapText(tester, 'Demandes');
      expect(find.text('Studio lumineux'), findsWidgets);
      expect(find.text('Nouvelle'), findsWidgets);
      expect(find.text('Répondue'), findsWidgets);
      expect(find.text('Annonce abcdefghjkmn'), findsOneWidget);
      expect(find.text('Charger plus'), findsOneWidget);
    });

    testWidgets('le sélecteur de statut filtre les demandes au serveur', (
      tester,
    ) async {
      final (app, _) = await openVisits(tester);
      await tapText(tester, 'Demandes');
      await tester.tap(find.byTooltip('Filtrer les demandes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Répondues').last);
      await tester.pumpAndSettle();
      expect(
        app.api.calls
            .lastWhere((call) => call.path.endsWith('/listings/leads'))
            .query?['status'],
        'answered',
      );
    });

    testWidgets('« Charger plus » suit le curseur', (tester) async {
      final (_, server) = await openVisits(tester);
      await tapText(tester, 'Demandes');
      await tapText(tester, 'Charger plus');
      expect(find.text('Maison des Pins'), findsOneWidget);
      expect(find.text('Charger plus'), findsNothing);
      expect(server.writes, isEmpty);
    });

    testWidgets('marquer comme répondu met à jour la ligne', (tester) async {
      final (_, server) = await openVisits(tester);
      await tapText(tester, 'Demandes');
      await tapText(tester, 'Studio lumineux');
      expect(find.text('Marquer comme répondu'), findsOneWidget);
      await tapText(tester, 'Marquer comme répondu');
      final post = server
          .writesTo('POST', '${server.listings}/leads/$leadId/answer')
          .single;
      expect(bodyOf(post.body), {'event_id': null});
    });

    testWidgets(
      'une demande introuvable est expliquée avec la fiche conservée',
      (tester) async {
        final (_, server) = await openVisits(tester);
        await tapText(tester, 'Demandes');
        server.script['POST /listings/leads/$leadId/answer'] = [
          VisitsApi.refusal('problem_lead_not_found', status: 404),
        ];
        await tapText(tester, 'Studio lumineux');
        await tapText(tester, 'Marquer comme répondu');
        expect(find.text('Cette demande n’existe pas.'), findsOneWidget);
        expect(find.text('Marquer comme répondu'), findsOneWidget);
      },
    );

    testWidgets(
      '« Planifier une visite » ouvre le formulaire pré-rempli puis répond à la demande',
      (tester) async {
        final (_, server) = await openVisits(tester);
        await tapText(tester, 'Demandes');
        await tapText(tester, 'Studio lumineux');
        await tapText(tester, 'Planifier une visite');
        expect(find.text('Marie K.'), findsOneWidget);
        expect(
          find.textContaining('Demande reçue sur « Studio lumineux »'),
          findsOneWidget,
        );
        await tapText(tester, 'Planifier');
        expect(server.writesTo('POST', server.planning), hasLength(1));
        final answer = server
            .writesTo('POST', '${server.listings}/leads/$leadId/answer')
            .single;
        expect(bodyOf(answer.body)['event_id'], visitId);
      },
    );

    testWidgets(
      'serveur sans la route des demandes : message clair et nouvel essai',
      (tester) async {
        final server = VisitsApi();
        server.script['GET /listings/leads'] = [
          apiProblem('agency/visits/problem_route_missing', status: 404),
        ];
        await openVisits(tester, server: server);
        await tapText(tester, 'Demandes');
        expect(find.textContaining('pas encore disponibles'), findsOneWidget);
        expect(find.text('Réessayer'), findsWidgets);
      },
    );
  });

  group('annonces', () {
    testWidgets('l’aperçu affiche indicateurs, onglets et annonces', (
      tester,
    ) async {
      await openVisits(tester, route: RouteName.agencyListingsHome);
      expect(find.text('Annonces'), findsWidgets);
      expect(find.text('Studio lumineux'), findsOneWidget);
      expect(find.text('Annonce sans titre'), findsOneWidget);
      expect(find.text('Publiées'), findsWidgets);
      expect(find.text('Brouillons'), findsWidgets);
      expect(find.byTooltip('Nouvelle annonce'), findsOneWidget);
      expect(find.text('Charger plus'), findsOneWidget);
    });

    testWidgets('« Charger plus » ajoute la page suivante', (tester) async {
      await openVisits(tester, route: RouteName.agencyListingsHome);
      await tapText(tester, 'Charger plus');
      expect(find.text('Maison des Pins'), findsOneWidget);
      expect(find.text('Charger plus'), findsNothing);
    });

    testWidgets('changer d’onglet demande la vue au serveur', (tester) async {
      final (app, _) = await openVisits(
        tester,
        route: RouteName.agencyListingsHome,
      );
      await tapText(tester, 'Brouillons (1)');
      final views = [
        for (final call in app.api.calls)
          if (call.path.endsWith('/listings/overview')) call.query?['view'],
      ];
      expect(views, containsAllInOrder(['all', 'draft']));
    });

    testWidgets('publication refusée : champs manquants nommés', (
      tester,
    ) async {
      final server = VisitsApi()..listing = fixture('listing_draft_incomplete');
      server.script['POST /listings/$listingId/publish'] = [
        VisitsApi.refusal('problem_listing_incomplete', status: 422),
      ];
      await openVisits(
        tester,
        server: server,
        route: RouteName.agencyListingItem,
        arguments: const ResourceArgs(listingId),
      );
      expect(find.text('Annonce sans titre'), findsWidgets);
      expect(
        find.textContaining('Pour publier, renseignez le titre, le prix'),
        findsWidgets,
      );
      await tapText(tester, 'Publier');
      final post = server
          .writesTo('POST', '${server.listings}/$listingId/publish')
          .single;
      expect(bodyOf(post.body), {'lock_version': 1});
      expect(
        find.textContaining(
          'Pour publier, renseignez le titre, le prix, la ville et la capacité d’accueil',
        ),
        findsWidgets,
      );
    });

    testWidgets('annonce complète : publication puis état publié', (
      tester,
    ) async {
      final server = VisitsApi()..listing = fixture('listing_draft_complete');
      await openVisits(
        tester,
        server: server,
        route: RouteName.agencyListingItem,
        arguments: const ResourceArgs(listingId),
      );
      server.listing = fixture('listing_published');
      await tapText(tester, 'Publier');
      expect(find.text('Annonce publiée.'), findsOneWidget);
      expect(find.text('Voir l’annonce publique'), findsOneWidget);
    });

    testWidgets('un 409 de version recharge l’annonce et l’explique', (
      tester,
    ) async {
      final server = VisitsApi()..listing = fixture('listing_draft_complete');
      server.script['POST /listings/$listingId/publish'] = [
        VisitsApi.refusal('problem_listing_stale', status: 409),
      ];
      await openVisits(
        tester,
        server: server,
        route: RouteName.agencyListingItem,
        arguments: const ResourceArgs(listingId),
      );
      await tapText(tester, 'Publier');
      expect(find.textContaining('modifiée entre-temps'), findsOneWidget);
    });

    testWidgets('archiver demande confirmation', (tester) async {
      final server = VisitsApi();
      await openVisits(
        tester,
        server: server,
        route: RouteName.agencyListingItem,
        arguments: const ResourceArgs(publishedListingId),
      );
      await tapText(tester, 'Archiver');
      expect(find.text('Archiver cette annonce ?'), findsOneWidget);
      expect(server.writes, isEmpty);
      await tester.tap(find.text('Archiver').last);
      await tester.pumpAndSettle();
      expect(
        server.writesTo(
          'POST',
          '${server.listings}/$publishedListingId/archive',
        ),
        hasLength(1),
      );
    });

    testWidgets(
      'création : prix saisi en unités majeures, ville refusée sous le champ',
      (tester) async {
        final (_, server) = await openVisits(
          tester,
          route: RouteName.agencyListingForm,
          arguments: const ListingFormArgs(),
        );
        expect(find.text('Nouvelle annonce'), findsWidgets);
        await tester.enterText(fieldOf('Titre'), 'Studio lumineux');
        await tester.enterText(fieldOf('Prix par nuit (XOF)'), '25000');
        await tapText(tester, 'Rechercher une ville (2 lettres minimum)');
        await tester.enterText(find.byType(TextField).last, 'cot');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cotonou').last);
        await tester.pumpAndSettle();
        await tapText(tester, 'Aucun');
        await tester.enterText(find.byType(TextField).last, 'pisc');
        await tester.pumpAndSettle();
        expect(find.text('Cuisine'), findsNothing);
        await tester.tap(find.text('Piscine'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Valider'));
        await tester.pumpAndSettle();
        server.script['POST /listings'] = [
          VisitsApi.refusal('problem_listing_city', status: 422),
        ];
        await tapText(tester, 'Enregistrer');
        final post = server.writesTo('POST', server.listings).single;
        expect(bodyOf(post.body)['amenities'], ['pool']);
        expect(bodyOf(post.body)['price_minor'], 25000);
        expect(bodyOf(post.body)['title'], 'Studio lumineux');
        expect(
          bodyOf(post.body)['city_id'],
          '01a1ef81-6b00-7000-8000-0000000000c1',
        );
        expect(
          find.textContaining('Cette ville n’existe pas dans le référentiel'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'modification : la version est envoyée et un 409 est expliqué',
      (tester) async {
        final server = VisitsApi();
        await openVisits(
          tester,
          server: server,
          route: RouteName.agencyListingItem,
          arguments: const ResourceArgs(publishedListingId),
        );
        await tapText(tester, 'Modifier');
        expect(find.text('Modifier l’annonce'), findsOneWidget);
        server.script['PATCH /listings/$publishedListingId'] = [
          VisitsApi.refusal('problem_listing_stale', status: 409),
        ];
        await tapText(tester, 'Enregistrer');
        final patch = server
            .writesTo('PATCH', '${server.listings}/$publishedListingId')
            .single;
        expect(bodyOf(patch.body)['lock_version'], 2);
        expect(find.textContaining('modifiée entre-temps'), findsOneWidget);
      },
    );
  });
}

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/visits_api.dart';
import 'support/visits_harness.dart';

void main() {
  group('comptable : lecture seule', () {
    VisitsApi accountant() => VisitsApi()..roles = 'agency/roles_accountant';

    testWidgets('l’accueil masque Demandes, Annonces et la planification', (
      tester,
    ) async {
      await openVisits(tester, server: accountant());
      expect(find.text('Mme Koffi'), findsOneWidget);
      expect(find.text('Demandes'), findsNothing);
      expect(find.byTooltip('Annonces'), findsNothing);
      expect(find.byTooltip('Planifier une visite'), findsNothing);
      expect(find.textContaining('Lecture seule'), findsOneWidget);
    });

    testWidgets('la fiche n’offre aucune action d’écriture', (tester) async {
      await openVisits(
        tester,
        server: accountant(),
        route: RouteName.agencyVisit,
        arguments: visitArgs(),
      );
      expect(find.text('Mme Koffi'), findsWidgets);
      expect(find.text('Confirmer la visite'), findsNothing);
      expect(find.text('Saisir le compte rendu'), findsNothing);
      expect(find.text('Déplacer ou modifier'), findsNothing);
      expect(find.text('Annuler la visite'), findsNothing);
    });

    testWidgets(
      'les annonces refusées par le serveur : message et nouvel essai',
      (tester) async {
        final server = accountant();
        server.script['GET /listings/overview'] = [
          VisitsApi.refusal('problem_listings_forbidden', status: 403),
        ];
        await openVisits(
          tester,
          server: server,
          route: RouteName.agencyListingsHome,
        );
        expect(find.textContaining('accéder aux annonces'), findsOneWidget);
        expect(find.text('Réessayer'), findsWidgets);
      },
    );
  });

  group('320 px sans débordement', () {
    const narrow = Size(320, 1800);

    for (final entry in {
      'accueil des visites': (RouteName.agencyVisitsHome, null),
      'fiche visite': (RouteName.agencyVisit, visitArgs()),
      'annonces': (RouteName.agencyListingsHome, null),
      'fiche annonce': (
        RouteName.agencyListingItem,
        const ResourceArgs(publishedListingId),
      ),
    }.entries) {
      testWidgets(entry.key, (tester) async {
        await openVisits(
          tester,
          route: entry.value.$1,
          arguments: entry.value.$2,
          size: narrow,
          textScale: 1.3,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('formulaire de visite', (tester) async {
      await openVisits(tester, size: narrow, textScale: 1.3);
      await tester.tap(find.byTooltip('Planifier une visite'));
      await tester.pumpAndSettle();
      expect(find.text('Nom'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('demandes', (tester) async {
      await openVisits(tester, size: narrow, textScale: 1.3);
      await tapText(tester, 'Demandes');
      expect(find.text('Studio lumineux'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

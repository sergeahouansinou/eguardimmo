import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

void main() {
  group('accueil biens et lots', () {
    testWidgets('onglet Biens : liste, adresse, nombre de lots, archivé', (
      tester,
    ) async {
      await openProperties(tester);
      expect(find.text('Résidence Roy'), findsOneWidget);
      expect(find.text('Villa des Pins'), findsOneWidget);
      expect(find.text('Ancien entrepôt'), findsOneWidget);
      expect(find.text('Archivé'), findsWidgets);
      expect(find.byTooltip('Nouveau bien'), findsOneWidget);
    });

    testWidgets('onglet Lots : badges libre / loué', (tester) async {
      await openProperties(tester);
      await tapText(tester, 'Lots');
      expect(find.text('Résidence Roy · A-1'), findsOneWidget);
      expect(find.text('Loué'), findsOneWidget);
      expect(find.text('Libre'), findsWidgets);
      expect(find.byTooltip('Nouveau lot'), findsOneWidget);
    });

    testWidgets('accueil → fiche bien → lot → propriétaires', (tester) async {
      final (app, _) = await openProperties(tester);
      await tapText(tester, 'Résidence Roy');
      expect(find.text('Immeuble'), findsOneWidget);
      expect(find.textContaining('12 rue des Lilas'), findsWidgets);
      expect(find.text('Référence du syndic'), findsOneWidget);
      await tapText(tester, 'Lots');
      await tapText(tester, 'A-1 · Appartement');
      expect(app.router.current.name, RouteName.agencyUnit);
      expect(find.text('Salon'), findsNothing);
      expect(find.text('BAIL-2026-0007'), findsOneWidget);
      await tapText(tester, 'Propriétaires');
      expect(find.text('Awa Diallo'), findsOneWidget);
      expect(find.textContaining('100 %'), findsOneWidget);
    });

    testWidgets('rôle comptable : lecture seule, aucune action d’écriture', (
      tester,
    ) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      await openProperties(tester, server: server);
      expect(find.byTooltip('Nouveau bien'), findsNothing);
      expect(find.textContaining('Lecture seule'), findsOneWidget);
      await tapText(tester, 'Résidence Roy');
      expect(find.text('Modifier'), findsNothing);
      expect(find.text('Archiver ce bien'), findsNothing);
    });

    testWidgets('liste en panne : message et reprise', (tester) async {
      final server = PropertiesApi();
      server.script['GET /properties'] = [networkFailure()];
      await openProperties(tester, server: server);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Résidence Roy'), findsOneWidget);
    });
  });

  group('fiche bien', () {
    testWidgets('archivage refusé : explication des lots actifs', (
      tester,
    ) async {
      final server = PropertiesApi();
      server.script['POST /properties/$propertyVilla/archive'] = [
        apiProblem(
          'agency/properties/problem_property_has_active_units',
          status: 409,
        ),
      ];
      await openProperties(
        tester,
        route: RouteName.agencyProperty,
        arguments: const ResourceArgs(propertyVilla),
        server: server,
      );
      await tapText(tester, 'Annonce');
      await tapText(tester, 'Archiver le bien');
      await tapText(tester, 'Oui, archiver');
      expect(find.textContaining('Archivez d’abord ses lots'), findsOneWidget);
    });

    testWidgets('contacts : ajout depuis la fiche, lien affiché', (
      tester,
    ) async {
      await openProperties(
        tester,
        route: RouteName.agencyProperty,
        arguments: const ResourceArgs(propertyRoy),
      );
      await tapText(tester, 'Propriétaires');
      expect(find.text('Cabinet Syndic Lyon'), findsOneWidget);
      expect(find.text('Ajouter un contact'), findsOneWidget);
    });

    testWidgets('lien profond sans identifiant valide : écran d’erreur', (
      tester,
    ) async {
      await openProperties(
        tester,
        route: RouteName.agencyProperty,
        arguments: const ResourceArgs('pas-un-uuid'),
      );
      expect(find.text('Résidence Roy'), findsNothing);
    });
  });
}

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/properties/widgets/property_quick_actions.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'lot_overflow.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

Future<(Harness, PropertiesApi)> _open(
  WidgetTester tester, {
  String property = propertyRoy,
  int tab = 0,
  PropertiesApi? server,
}) => openProperties(
  tester,
  route: RouteName.agencyProperty,
  arguments: ResourceArgs(property, tab: tab),
  server: server,
);

Future<void> _back(WidgetTester tester) async {
  final back = find.byTooltip('Retour');
  await tester.tap(back.evaluate().isEmpty ? find.text('Fermer') : back);
  await tester.pumpAndSettle();
}

void main() {
  group('63 · détails du bien', () {
    testWidgets('aperçu : hero, onglets, identité, chiffres, locataire', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Détails'), findsOneWidget);
      expect(find.text('Partiellement loué'), findsWidgets);
      expect(find.text('1 / 2'), findsOneWidget);
      for (final tab in ['Aperçu', 'Occupation', 'Propriétaires']) {
        expect(find.text(tab), findsOneWidget);
      }
      expect(find.text('Lots'), findsNWidgets(2));
      expect(find.text('Résidence Roy'), findsOneWidget);
      expect(find.text('Immeuble'), findsOneWidget);
      expect(find.textContaining('12 rue des Lilas'), findsOneWidget);
      expect(find.text('Lots actifs'), findsOneWidget);
      expect(find.text('120,5 m²'), findsOneWidget);
      expect(find.text('Centre-ville'), findsOneWidget);
      expect(find.text('Référence du syndic'), findsOneWidget);
      expect(find.text('SY-204'), findsOneWidget);
      expect(find.text('Locataire actif'), findsOneWidget);
      expect(find.text('Awa Diallo'), findsOneWidget);
      expect(find.text('En cours'), findsOneWidget);
      expect(find.text('Emplacement'), findsOneWidget);
      expect(find.byTooltip('Modifier le bien'), findsOneWidget);
    });

    testWidgets('actions rapides : lots, photos, annonce, modifier', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      final routes = {
        'Lots': RouteName.agencyPropertyUnits,
        'Photos': RouteName.agencyPropertyGallery,
        'Annonce': RouteName.agencyListingActions,
        'Modifier': RouteName.agencyPropertyForm,
      };
      for (final MapEntry(:key, :value) in routes.entries) {
        await tester.tap(
          find.descendant(
            of: find.byType(PropertyQuickActions),
            matching: find.text(key),
          ),
        );
        await tester.pumpAndSettle();
        expect(app.router.current.name, value, reason: key);
        await _back(tester);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('partager : copie le nom et l’adresse', (tester) async {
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
      await tester.tap(find.text('Partager'));
      await tester.pumpAndSettle();
      expect(copied, 'Résidence Roy, 12 rue des Lilas, 69003 Lyon');
      expect(find.text('Adresse du bien copiée'), findsOneWidget);
    });

    testWidgets('occupation : taux, barre et calendrier', (tester) async {
      await _open(tester, tab: 1);
      expect(find.text('1 / 3 lots occupés'), findsOneWidget);
      expect(find.text('33 %'), findsOneWidget);
      expect(find.bySemanticsLabel('Taux d’occupation 33 %'), findsOneWidget);
      expect(find.bySemanticsLabel('Occupation sur 30 jours'), findsOneWidget);
      for (final legend in ['Loué', 'Réservé', 'Libre']) {
        expect(find.text(legend), findsWidgets);
      }
    });

    testWidgets('lots : lignes, annexe, liens', (tester) async {
      final (app, _) = await _open(tester, tab: 2);
      expect(find.text('3 lots actifs'), findsOneWidget);
      expect(find.text('A-1 · Appartement'), findsOneWidget);
      expect(find.text('Annexe de A-1'), findsOneWidget);
      expect(find.text('Occupé'), findsOneWidget);
      expect(find.text('Disponible'), findsNWidgets(2));
      await tapText(tester, 'Voir tous les lots');
      expect(app.router.current.name, RouteName.agencyPropertyUnits);
    });

    testWidgets('un lot ouvre sa fiche', (tester) async {
      final (app, _) = await _open(tester, tab: 2);
      await tapText(tester, 'A-1 · Appartement');
      expect(app.router.current.name, RouteName.agencyUnit);
    });

    testWidgets('lots en masse : références à la suite et toast', (
      tester,
    ) async {
      final (app, _) = await _open(tester, tab: 2);
      await tapText(tester, 'Créer des lots en masse');
      expect(find.text('Créer des lots'), findsOneWidget);
      expect(find.textContaining('A-3, A-4…'), findsOneWidget);
      expect(find.text('Créer 3 lot(s)'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Plus'));
      await tester.pumpAndSettle();
      expect(find.text('Créer 4 lot(s)'), findsOneWidget);
      await tapText(tester, 'Créer 4 lot(s)');
      final posts = writesOf(app).where((c) => c.path.endsWith('/units'));
      expect(posts.map((c) => bodyOf(c)['reference']), [
        'A-3',
        'A-4',
        'A-5',
        'A-6',
      ]);
      expect(bodyOf(posts.first)['property_id'], propertyRoy);
      expect(find.text('4 lot(s) créé(s)'), findsOneWidget);
    });

    testWidgets('lots en masse : annulation sans écriture', (tester) async {
      final (app, _) = await _open(tester, tab: 2);
      await tapText(tester, 'Créer des lots en masse');
      await tapText(tester, 'Annuler');
      expect(writesOf(app), isEmpty);
    });

    testWidgets('lots en masse : référence prise, le suivant est tenté', (
      tester,
    ) async {
      final server = PropertiesApi();
      server.script['POST /units'] = [
        apiProblem(
          'agency/properties/problem_unit_reference_taken',
          status: 409,
        ),
      ];
      final (app, _) = await _open(tester, tab: 2, server: server);
      await tapText(tester, 'Créer des lots en masse');
      await tester.tap(find.bySemanticsLabel('Moins'));
      await tester.tap(find.bySemanticsLabel('Moins'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Créer 1 lot(s)');
      final posts = writesOf(app).where((c) => c.path.endsWith('/units'));
      expect(posts.map((c) => bodyOf(c)['reference']), ['A-3', 'A-4']);
      expect(find.text('1 lot(s) créé(s)'), findsOneWidget);
    });

    testWidgets('lots en masse : refus du serveur expliqué', (tester) async {
      final server = PropertiesApi();
      server.script['POST /units'] = [
        apiProblem('agency/properties/problem_house_single_unit', status: 409),
      ];
      await _open(tester, tab: 2, server: server);
      await tapText(tester, 'Créer des lots en masse');
      await tapText(tester, 'Créer 3 lot(s)');
      expect(
        find.textContaining('Une maison n’a qu’un seul lot'),
        findsOneWidget,
      );
    });

    testWidgets('propriétaires et contacts du site', (tester) async {
      await _open(tester, tab: 3);
      expect(find.text('Propriétaires'), findsWidgets);
      expect(find.text('Awa Diallo'), findsOneWidget);
      expect(find.textContaining('Pleine propriété · depuis'), findsOneWidget);
      expect(find.text('100 %'), findsOneWidget);
      expect(find.text('Contacts du site'), findsOneWidget);
      expect(find.text('Cabinet Syndic Lyon'), findsOneWidget);
      expect(find.text('Syndic · Tout le bien'), findsOneWidget);
      expect(find.byTooltip('Ajouter un contact'), findsOneWidget);
    });

    testWidgets('+ propriétaire : choix du lot puis saisie', (tester) async {
      await _open(tester, tab: 3);
      await tester.tap(find.byTooltip('Ajouter un propriétaire'));
      await tester.pumpAndSettle();
      expect(find.text('Lot concerné'), findsOneWidget);
      await tester.tap(find.textContaining('Lot ').last);
      await tester.pumpAndSettle();
      expect(find.text('Part (%)'), findsOneWidget);
    });

    testWidgets('bien sans lot : états vides', (tester) async {
      await _open(tester, property: propertyVilla, tab: 2);
      expect(find.text('Aucun lot actif'), findsOneWidget);
      await tapText(tester, 'Propriétaires');
      expect(find.text('Aucun propriétaire renseigné'), findsOneWidget);
      expect(find.byTooltip('Ajouter un propriétaire'), findsNothing);
    });

    testWidgets('bien archivé : badge et restauration', (tester) async {
      final (app, _) = await _open(tester, property: propertyArchived);
      expect(find.text('Archivé'), findsOneWidget);
      await tapText(tester, 'Restaurer ce bien');
      final write = writesOf(app).single;
      expect(write.method, 'DELETE');
      expect(write.path, endsWith('/properties/$propertyArchived/archive'));
      expect(find.text('Bien restauré avec succès'), findsOneWidget);
    });

    testWidgets('rôle comptable : aucune action d’écriture', (tester) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      await _open(tester, tab: 2, server: server);
      expect(find.byTooltip('Modifier le bien'), findsNothing);
      expect(find.text('Créer des lots en masse'), findsNothing);
      await tapText(tester, 'Propriétaires');
      expect(find.byTooltip('Ajouter un contact'), findsNothing);
      expect(find.byTooltip('Ajouter un propriétaire'), findsNothing);
    });

    testWidgets('chargement du bien en panne : message et reprise', (
      tester,
    ) async {
      final server = PropertiesApi();
      server.script['GET /properties/$propertyRoy'] = [networkFailure()];
      await _open(tester, server: server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Résidence Roy'), findsOneWidget);
    });

    for (final tab in [0, 1, 2, 3]) {
      testWidgets('onglet $tab · 320 et 375 px, texte ×2 : aucun débordement', (
        tester,
      ) async {
        await expectNoOverflow(
          tester,
          route: RouteName.agencyProperty,
          arguments: ResourceArgs(propertyRoy, tab: tab),
        );
      });
    }
  });
}

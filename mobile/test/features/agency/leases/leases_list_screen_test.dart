import 'package:eguardimmo/core/widgets/skeleton.dart';
import 'package:eguardimmo/features/agency/kit/kit_controls.dart';
import 'package:eguardimmo/features/agency/kit/kit_fields.dart';
import 'package:eguardimmo/features/agency/leases/screens/leases_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';

LeasesApi _server() => LeasesApi()
  ..page = apiFixture('agency/leases/list_page')
  ..pageNext = apiEmptyPage();

const _tabs = [
  'Tous',
  'En cours',
  'Préavis',
  'À venir',
  'Brouillons',
  'Terminés',
];

void main() {
  group('liste des contrats', () {
    testWidgets('titre, recherche, en-tête de colonnes et lignes du registre', (
      tester,
    ) async {
      await openLeases(tester, _server());
      expect(find.byType(LeasesScreen), findsOneWidget);
      expect(find.text('Contrats'), findsOneWidget);
      expect(find.text('Bien, locataire, référence…'), findsOneWidget);
      expect(find.text('Propriété / locataire'), findsOneWidget);
      expect(find.text('Résidence Les Tilleuls'), findsNWidgets(2));
      expect(find.text('Awa Diallo, Koffi Mensah'), findsOneWidget);
      expect(find.text('A12'), findsOneWidget);
      expect(find.text('En cours'), findsWidgets);
      expect(find.text('Préavis'), findsOneWidget);
      expect(find.text('À venir'), findsOneWidget);
      expect(find.text('Brouillon'), findsOneWidget);
      expect(find.byTooltip('Nouveau contrat'), findsOneWidget);
      expect(find.byTooltip('Filtres'), findsOneWidget);
    });

    testWidgets('le statut filtre la liste et le menu donne les effectifs', (
      tester,
    ) async {
      final server = _server();
      await openLeases(tester, server);
      await tapAndSettle(tester, find.byType(KitStatusSelect));
      const counts = ['6', '3', '1', '1', '1', '0'];
      for (var i = 0; i < _tabs.length; i++) {
        final item = find.byType(PopupMenuItem<int>).at(i);
        expect(
          find.descendant(of: item, matching: find.text(_tabs[i])),
          findsOneWidget,
          reason: _tabs[i],
        );
        expect(
          find.descendant(of: item, matching: find.text(counts[i])),
          findsOneWidget,
          reason: _tabs[i],
        );
      }
      await tapAndSettle(tester, find.byType(PopupMenuItem<int>).at(2));
      expect(find.text('Villa des Pins'), findsOneWidget);
      expect(find.text('Résidence Les Tilleuls'), findsNothing);
      final reads = server.reads.where((c) => c.path.endsWith('/leases'));
      expect(reads, hasLength(1));
      expect(reads.single.query?.containsKey('phase'), isFalse);
    });

    testWidgets('la recherche couvre bien, locataire, lot et référence', (
      tester,
    ) async {
      await openLeases(tester, _server());
      Future<void> search(String text) async {
        await tester.enterText(find.byType(TextField).first, text);
        await tester.pumpAndSettle();
      }

      await search('celestin');
      expect(find.text('Célestin Houdo'), findsOneWidget);
      expect(find.text('Awa Diallo, Koffi Mensah'), findsNothing);
      await search('villa');
      expect(find.text('Villa des Pins'), findsOneWidget);
      expect(find.text('Célestin Houdo'), findsNothing);
      await search('BAIL-2026-0014');
      expect(find.text('Samson Kadja'), findsOneWidget);
      await search('p-12');
      expect(find.text('Eugène Tonon'), findsOneWidget);
      await search('introuvable');
      expect(find.text('Aucun contrat trouvé'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou vos filtres.'),
        findsOneWidget,
      );
    });

    testWidgets('filtres : régime côté liste, archivés côté serveur', (
      tester,
    ) async {
      final server = _server();
      await openLeases(tester, server);
      await tapAndSettle(tester, find.byTooltip('Filtres'));
      expect(find.text('Filtrer les contrats'), findsOneWidget);
      expect(find.text('Régime du bail'), findsOneWidget);
      expect(find.text('Afficher les contrats archivés'), findsOneWidget);
      expect(find.text('Baux terminés et classés'), findsOneWidget);
      await tapAndSettle(
        tester,
        find.byWidgetPredicate(
          (w) => w is KitPickField && w.semanticLabel == 'Régime du bail',
        ),
      );
      await tapAndSettle(tester, find.text('Bail mobilité'));
      expect(find.text('Samson Kadja'), findsOneWidget);
      expect(find.text('Awa Diallo, Koffi Mensah'), findsNothing);
      await tapAndSettle(tester, find.text('Réinitialiser'));
      expect(find.text('Awa Diallo, Koffi Mensah'), findsOneWidget);
      server.script['GET /leases'] = [
        apiFixture('agency/leases/list_page_archived'),
      ];
      await tapAndSettle(tester, find.byType(KitSwitch));
      final reads = server.reads.where((c) => c.path.endsWith('/leases'));
      expect(reads.last.query?['archived'], 1);
      expect(find.text('Rodrigue Koutonde'), findsOneWidget);
      await tapAndSettle(tester, find.text('Appliquer'));
      expect(find.text('Filtrer les contrats'), findsNothing);
      expect(find.text('Rodrigue Koutonde'), findsOneWidget);
    });

    testWidgets('liste vide : message de la planche', (tester) async {
      final server = LeasesApi()
        ..page = apiEmptyPage()
        ..pageNext = apiEmptyPage();
      await openLeases(tester, server);
      expect(find.text('Aucun contrat trouvé'), findsOneWidget);
      expect(find.text('Propriété / locataire'), findsNothing);
    });

    testWidgets('erreur de chargement : message et nouvel essai', (
      tester,
    ) async {
      final server = _server();
      server.script['GET /leases'] = [
        LeasesApi.refusal('problem_forbidden', status: 403),
      ];
      await openLeases(tester, server);
      expect(find.byType(Skeleton), findsNothing);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapAndSettle(tester, find.text('Réessayer'));
      expect(find.text('Awa Diallo, Koffi Mensah'), findsOneWidget);
    });

    testWidgets('comptable : lecture seule, pas de création', (tester) async {
      final server = _server()..roles = 'agency/roles_accountant';
      await openLeases(tester, server);
      expect(find.text('Awa Diallo, Koffi Mensah'), findsOneWidget);
      expect(find.byTooltip('Nouveau contrat'), findsNothing);
    });

    testWidgets('toucher une ligne ouvre le contrat', (tester) async {
      final server = _server();
      await openLeases(tester, server);
      await tapAndSettle(tester, find.text('Awa Diallo, Koffi Mensah'));
      expect(
        server.reads.any((c) => c.path == '${server.base}/leases/$leaseId'),
        isTrue,
      );
    });

    testWidgets('320 px et texte à 200 % : aucun débordement', (tester) async {
      for (final scale in [1.0, 2.0]) {
        await openLeases(
          tester,
          _server(),
          size: const Size(320, 800),
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: 'échelle $scale');
      }
    });
  });
}

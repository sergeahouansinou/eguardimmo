import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/recovery/widgets/recovery_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/harness.dart' show Harness;
import 'recovery_harness.dart';

Finder _search() => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == 'Rechercher un dossier…',
);

Future<(Harness, RecoveryApi)> _home(
  WidgetTester tester, {
  RecoveryApi? server,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) => openRecovery(
  tester,
  path: RouteName.agencyRecoveryHome,
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  group('liste des dossiers (planche 159)', () {
    testWidgets('titre, bannière des impayés, chiffres et dossiers actifs', (
      tester,
    ) async {
      await _home(tester);
      expect(find.text('Recouvrements'), findsOneWidget);
      expect(find.textContaining('1 locataire'), findsOneWidget);
      expect(find.text('Impayés sans dossier de recouvrement'), findsOneWidget);
      for (final label in [
        'Ouverts',
        'Dû en dossier',
        'Plans d’apurement',
        'Mises en demeure',
        'Contentieux',
        'Âge moyen',
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(find.text('RC-2026-0001'), findsOneWidget);
      expect(find.text('RC-2026-0002'), findsOneWidget);
      expect(find.text('RC-2026-0003'), findsOneWidget);
      expect(find.text('RC-2026-0005'), findsOneWidget);
      expect(find.text('RC-2026-0004'), findsNothing);
    });

    testWidgets('chiffres calculés sur les dossiers actifs', (tester) async {
      await _home(tester);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('1'), findsNWidgets(3));
      expect(moneyText('4 850,00'), findsOneWidget);
      expect(find.text('28 j'), findsOneWidget);
    });

    testWidgets('ligne de dossier : statut, phase, locataire, dû, compteurs', (
      tester,
    ) async {
      await _home(tester);
      expect(find.text('En plan'), findsOneWidget);
      expect(find.text('Amiable'), findsOneWidget);
      expect(find.text('Relance'), findsOneWidget);
      expect(find.text('Mise en demeure'), findsWidgets);
      expect(find.text('Contentieux'), findsWidgets);
      expect(find.text('Louis Martin · BL-2026-00002'), findsOneWidget);
      expect(find.text('Dû :'), findsNWidgets(4));
      expect(moneyText('1 200,00'), findsOneWidget);
      expect(find.text('Ouvert le 22 nov. 2026'), findsOneWidget);
      expect(find.text('2 créances'), findsOneWidget);
      expect(find.text('1 créance'), findsNWidgets(2));
      expect(find.text('2 actions'), findsNWidgets(2));
      expect(find.text('1 action'), findsNWidgets(2));
    });

    testWidgets('recherche : numéro, locataire, bail, sans casse', (
      tester,
    ) async {
      await _home(tester);
      await tester.enterText(_search(), 'durand');
      await tester.pumpAndSettle();
      expect(find.text('RC-2026-0003'), findsOneWidget);
      expect(find.text('RC-2026-0002'), findsNothing);
      await tester.enterText(_search(), 'bl-2026-00002');
      await tester.pumpAndSettle();
      expect(find.text('RC-2026-0002'), findsOneWidget);
      expect(find.text('RC-2026-0003'), findsNothing);
      await tester.enterText(_search(), 'rc-2026-0005');
      await tester.pumpAndSettle();
      expect(find.text('RC-2026-0005'), findsOneWidget);
    });

    testWidgets('recherche sans résultat : message centré', (tester) async {
      await _home(tester);
      await tester.enterText(_search(), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucun dossier de recouvrement'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou vos filtres.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'feuille de filtres : phase et statut, puce, réinitialisation',
      (tester) async {
        await _home(tester);
        await tester.tap(tapTarget('Filtres'));
        await tester.pumpAndSettle();
        expect(find.text('Filtrer les dossiers'), findsOneWidget);
        for (final label in [
          'Toutes',
          'Amiable',
          'Relance',
          'Mise en demeure',
          'Contentieux',
          'Tous',
          'Actifs',
          'Plan d’apurement',
          'Clôturés',
          'Irrécouvrables',
        ]) {
          expect(find.text(label), findsWidgets, reason: label);
        }
        await tapLast(tester, 'Mise en demeure');
        await tester.tap(find.text('Appliquer'));
        await tester.pumpAndSettle();
        expect(find.text('RC-2026-0003'), findsOneWidget);
        expect(find.text('RC-2026-0002'), findsNothing);
        expect(find.byType(FilterTag), findsOneWidget);
        await tester.tap(find.byType(FilterTag));
        await tester.pumpAndSettle();
        expect(find.text('RC-2026-0002'), findsOneWidget);
      },
    );

    testWidgets('statut Clôturés : le dossier clos apparaît avec son badge', (
      tester,
    ) async {
      await _home(tester);
      await tester.tap(tapTarget('Filtres'));
      await tester.pumpAndSettle();
      await tapLast(tester, 'Clôturés');
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('RC-2026-0004'), findsOneWidget);
      expect(find.text('RC-2026-0001'), findsNothing);
      expect(find.text('Clôturé'), findsWidgets);
      expect(find.text('Clôturés'), findsOneWidget);
    });

    testWidgets('réinitialiser dans la feuille referme et rétablit', (
      tester,
    ) async {
      await _home(tester);
      await tester.tap(tapTarget('Filtres'));
      await tester.pumpAndSettle();
      await tapLast(tester, 'Contentieux');
      await tester.tap(find.text('Réinitialiser'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les dossiers'), findsNothing);
      expect(find.text('RC-2026-0002'), findsOneWidget);
    });

    testWidgets('liste vide : message centré, sans dossier', (tester) async {
      final server = RecoveryApi()
        ..cases = []
        ..acts = {};
      await _home(tester, server: server);
      expect(find.text('Aucun dossier de recouvrement'), findsOneWidget);
      expect(find.text('Ouverts'), findsOneWidget);
    });

    testWidgets('erreur de chargement : message et reprise', (tester) async {
      final server = RecoveryApi();
      server.script['GET /recovery/cases'] = [
        apiProblem('agency/problem_transition_invalid', status: 500),
      ];
      await _home(tester, server: server);
      expect(find.text('Réessayer'), findsWidgets);
      expect(find.text('RC-2026-0001'), findsNothing);
      await tester.tap(find.text('Réessayer').first);
      await tester.pumpAndSettle();
      expect(find.text('RC-2026-0001'), findsOneWidget);
    });

    testWidgets('erreur des impayés : bannière en échec, liste conservée', (
      tester,
    ) async {
      final server = RecoveryApi();
      server.script['GET /recovery/debts'] = [
        apiProblem('agency/problem_transition_invalid', status: 500),
      ];
      await _home(tester, server: server);
      expect(find.text('RC-2026-0001'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 locataire'), findsOneWidget);
    });

    testWidgets('un dossier ouvre son détail', (tester) async {
      await _home(tester);
      await tapText(tester, 'RC-2026-0002');
      expect(find.text('Louis Martin'), findsOneWidget);
      expect(find.text('Historique des actions'), findsOneWidget);
    });

    testWidgets('Nouveau dossier : icône et bannière mènent à l’ouverture', (
      tester,
    ) async {
      await _home(tester);
      await tester.tap(tapTarget('Nouveau dossier'));
      await tester.pumpAndSettle();
      expect(find.text('1. Locataire'), findsOneWidget);
      expect(find.text('Sélectionnez d’abord un locataire'), findsOneWidget);
      await tester.tap(tapTarget('Retour'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Impayés sans dossier de recouvrement');
      expect(find.text('1. Locataire'), findsOneWidget);
    });

    testWidgets('comptable : ni icône ni lien de création', (tester) async {
      await _home(
        tester,
        server: RecoveryApi()..roles = 'agency/roles_accountant',
      );
      expect(find.text('RC-2026-0001'), findsOneWidget);
      expect(tapTarget('Nouveau dossier'), findsNothing);
      await tapText(tester, 'Impayés sans dossier de recouvrement');
      expect(find.text('1. Locataire'), findsNothing);
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await _home(tester, size: const Size(320, 4000), textScale: 2);
      expect(tester.takeException(), isNull);
      expect(find.text('RC-2026-0001', skipOffstage: false), findsOneWidget);
    });
  });
}

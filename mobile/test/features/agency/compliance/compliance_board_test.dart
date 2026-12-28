import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/compliance_api.dart';
import 'support/compliance_harness.dart';

void main() {
  group('Tableau de conformité', () {
    testWidgets(
      'synthèse : compteurs, obligations, prochaine échéance, alertes',
      (tester) async {
        await pumpCompliance(tester);
        expect(find.text('Conformité'), findsOneWidget);
        expect(find.text('Valides'), findsOneWidget);
        expect(find.text('À renouveler'), findsWidgets);
        expect(find.text('Échues'), findsOneWidget);
        expect(find.text('3 sur 4'), findsOneWidget);
        expect(find.text('Obligations de l’agence'), findsOneWidget);
        expect(find.text('Couverte'), findsOneWidget);
        expect(find.text('Manquante'), findsOneWidget);
        expect(
          find.text('Responsabilité civile professionnelle'),
          findsOneWidget,
        );
        expect(find.text('Prochaine échéance'), findsOneWidget);
        expect(find.text('Alertes'), findsOneWidget);
        expect(find.text('Pièces (4)'), findsOneWidget);
      },
    );

    testWidgets('un compteur ouvre la liste filtrée sur cet état', (
      tester,
    ) async {
      await pumpCompliance(tester);
      await tapText(tester, 'Échues');
      expect(
        find.text('Diagnostic de performance énergétique'),
        findsOneWidget,
      );
      expect(find.text('Carte professionnelle'), findsNothing);
      expect(find.text('Garantie financière'), findsNothing);
    });

    testWidgets(
      'la liste des pièces est triée par échéance, sans échéance en dernier',
      (tester) async {
        await pumpCompliance(tester);
        await tapText(tester, 'Pièces (4)');
        final titles = [
          'Diagnostic de performance énergétique',
          'Garantie financière',
          'Carte professionnelle',
          'Diagnostic amiante',
        ];
        final tops = [
          for (final t in titles) tester.getTopLeft(find.text(t).first).dy,
        ];
        expect(tops, orderedEquals([...tops]..sort()));
      },
    );

    testWidgets('une pièce sans échéance le dit sur sa ligne', (tester) async {
      await pumpCompliance(tester);
      await tapText(tester, 'Pièces (4)');
      expect(find.text('Sans échéance'), findsOneWidget);
    });

    testWidgets('ouvrir une pièce affiche sa fiche', (tester) async {
      final rig = await pumpCompliance(tester);
      await tapText(tester, 'Pièces (4)');
      await tapText(tester, 'Diagnostic de performance énergétique');
      expect(rig.currentRoute, RouteName.agencyCertificate);
      expect(find.text('Fiche'), findsOneWidget);
    });

    testWidgets('aucune pièce : message simple', (tester) async {
      final server = ComplianceApi()
        ..certificates = complianceFixture('certificates_empty');
      await pumpCompliance(tester, server: server);
      await tapText(tester, 'Pièces (0)');
      expect(find.text('Aucune pièce n’est encore suivie.'), findsOneWidget);
    });

    testWidgets('lecture seule : pas de bouton Ajouter', (tester) async {
      await pumpCompliance(
        tester,
        server: ComplianceApi()..roles = 'agency/roles_accountant',
      );
      expect(find.byTooltip('Ajouter'), findsNothing);
    });

    testWidgets('droit d’écriture : le bouton Ajouter ouvre le formulaire', (
      tester,
    ) async {
      final rig = await pumpCompliance(tester);
      await tester.tap(find.byTooltip('Ajouter'));
      await tester.pumpAndSettle();
      expect(rig.currentRoute, RouteName.agencyCertificateNew);
      expect(find.text('Nouvelle pièce'), findsOneWidget);
    });

    testWidgets(
      'une obligation manquante propose de la créer, type prérempli',
      (tester) async {
        await pumpCompliance(tester);
        await tapText(tester, 'Responsabilité civile professionnelle');
        expect(find.text('Nouvelle pièce'), findsOneWidget);
        expect(
          find.text('Responsabilité civile professionnelle'),
          findsOneWidget,
        );
        expect(find.text('Votre agence'), findsOneWidget);
      },
    );

    testWidgets('panne de lecture : message puis rechargement', (tester) async {
      final server = ComplianceApi()..listFailure = networkFailure();
      await pumpCompliance(tester, server: server);
      expect(find.text('Obligations de l’agence'), findsNothing);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tapText(tester, 'Réessayer');
      expect(find.text('Obligations de l’agence'), findsOneWidget);
    });

    for (final width in [320.0, 375.0]) {
      testWidgets('sans débordement à ${width.toInt()} px, texte agrandi', (
        tester,
      ) async {
        await pumpCompliance(tester, size: Size(width, 900), textScale: 1.3);
        expect(tester.takeException(), isNull);
        await tapText(tester, 'Pièces (4)');
        expect(tester.takeException(), isNull);
      });
    }
  });
}

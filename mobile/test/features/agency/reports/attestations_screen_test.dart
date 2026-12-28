import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../money/select_helper.dart';
import 'reports_harness.dart';

const _tall = Size(390, 2400);
const _narrow = Size(320, 2400);

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('attestations', () {
    testWidgets('bail prérempli : formulaire prêt, émission et partage', (
      tester,
    ) async {
      final app = await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        size: _tall,
      );
      expect(find.text('BL-2026-76772'), findsOneWidget);
      await _tapText(tester, 'Générer l’attestation');
      final post = callsTo(app, 'POST', '/attestations').single;
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Attestation générée.'), findsOneWidget);
      expect(find.text('ATT-000001 émise'), findsOneWidget);
      await _tapText(tester, 'Partager');
      expect(app.sharer.shared.single.mimeType, 'application/pdf');
      expect(app.sharer.shared.single.fileName, 'ATT-000001.pdf');
    });

    testWidgets('sans bail : émission impossible, invitation à choisir', (
      tester,
    ) async {
      final app = await pumpReports(
        tester,
        screen: Screen.attestations,
        size: _tall,
      );
      expect(find.text('Choisir un bail'), findsOneWidget);
      final button = find.widgetWithText(
        ElevatedButton,
        'Générer l’attestation',
      );
      if (button.evaluate().isNotEmpty) {
        expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
      }
      expect(callsTo(app, 'POST', '/attestations'), isEmpty);
    });

    testWidgets('choix d’un bail par recherche', (tester) async {
      await pumpReports(tester, screen: Screen.attestations, size: _tall);
      await _tapText(tester, 'Choisir un bail');
      expect(find.textContaining('BL-2026-76772'), findsOneWidget);
      await tester.tap(find.textContaining('BL-2026-76772'));
      await tester.pumpAndSettle();
      expect(find.text('Changer'), findsOneWidget);
    });

    testWidgets('aucun loyer payé : message du serveur sous le formulaire', (
      tester,
    ) async {
      final server = ReportsApi()
        ..overrides['POST /reporting/leases/$leaseId/attestations'] =
            apiProblem(
              'agency/reports/problem_attestation_nothing_paid',
              status: 422,
            );
      await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        server: server,
        size: _tall,
      );
      await _tapText(tester, 'Générer l’attestation');
      expect(find.textContaining('Aucun encaissement'), findsOneWidget);
      expect(find.text('Attestation générée.'), findsNothing);
    });

    testWidgets('comptable : lecture seule expliquée', (tester) async {
      final server = ReportsApi()..roles = 'agency/roles_accountant';
      await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        server: server,
        size: _tall,
      );
      expect(find.textContaining('réservée aux rôles'), findsOneWidget);
    });

    testWidgets('type domicile : champ de période remplacé par la date', (
      tester,
    ) async {
      await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        size: _tall,
      );
      await choose(tester, 'Type d’attestation', 'Attestation de domicile');
      expect(find.text('Situation à la date du jour'), findsOneWidget);
      expect(find.text('Mois dernier'), findsNothing);
    });

    testWidgets('320 px : aucun débordement', (tester) async {
      await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        size: _narrow,
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

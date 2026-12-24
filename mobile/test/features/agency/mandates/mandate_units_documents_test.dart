import 'package:eguardimmo/features/agency/kit/kit_controls.dart';
import 'package:eguardimmo/features/agency/mandates/services/mandate_files_service.dart';
import 'package:eguardimmo/features/agency/mandates/widgets/mandate_tabs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../documents/support/fake_platform_file.dart';
import 'support/mandate_dates.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

Future<void> openTab(WidgetTester tester, String label) async {
  final tab = find.descendant(
    of: find.byType(MandateTabs),
    matching: find.text(label),
  );
  await tester.ensureVisible(tab);
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

Finder shareSwitch(String name) => find.byWidgetPredicate(
  (widget) =>
      widget is KitSwitch &&
      widget.label == 'Partager $name avec le propriétaire',
);

void main() {
  tearDown(() => MandateFilePicker.instance = const MandateFilePicker());

  group('logements', () {
    testWidgets('ajouter un logement passe par la recherche puis l’écriture', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await openTab(tester, 'Logements');
      await tapText(tester, 'Ajouter un logement');
      expect(find.text('Référence du lot ou nom du bien'), findsOneWidget);
      await tapText(tester, 'Résidence Roy · LOT-28756');
      expect(server.bodyOf(server.writesTo('POST', '/units').single), {
        'lock_version': 3,
        'unit_id': secondUnitId,
      });
      expect(find.text('Logement ajouté au mandat'), findsOneWidget);
    });

    testWidgets('le dernier logement ne peut pas sortir du mandat', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await openTab(tester, 'Logements');
      await tester.tap(
        find.text('Dernier logement : mettez fin au mandat'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sortir du mandat'), findsNothing);
      expect(server.writes, isEmpty);
    });

    testWidgets('sortir un logement demande confirmation puis envoie la date', (
      tester,
    ) async {
      final server = MandatesApi()
        ..detail = mandatesFixture('detail_two_units');
      await openMandate(tester, server: server);
      await openTab(tester, 'Logements');
      await tester.tap(find.text('Sortir ce logement du mandat').first);
      await tester.pumpAndSettle();
      expect(find.text('Sortir du mandat'), findsOneWidget);
      expect(
        find.text(
          'Résidence Roy ne sera plus géré par l’agence à compter d’aujourd’hui. Les baux en cours restent consultables.',
        ),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
      await tester.tap(find.text('Sortir le logement'));
      await tester.pumpAndSettle();
      final call = server.writesTo('POST', '/end').single;
      expect(call.path, endsWith('/units/$lineId/end'));
      expect(server.bodyOf(call), {'lock_version': 3, 'end_date': isoToday()});
      expect(find.text('Logement sorti du mandat'), findsOneWidget);
    });

    testWidgets('renoncer à sortir un logement n’envoie rien', (tester) async {
      final server = MandatesApi()
        ..detail = mandatesFixture('detail_two_units');
      await openMandate(tester, server: server);
      await openTab(tester, 'Logements');
      await tester.tap(find.text('Sortir ce logement du mandat').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Non, garder'));
      await tester.pumpAndSettle();
      expect(find.text('Sortir du mandat'), findsNothing);
      expect(server.writes, isEmpty);
    });

    testWidgets('retirer un logement est réservé au brouillon', (tester) async {
      final server = MandatesApi()
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandate(tester, server: server, id: draftId);
      await openTab(tester, 'Logements');
      expect(find.text('Sortir ce logement du mandat'), findsNothing);
      await tapText(tester, 'Retirer ce logement');
      expect(find.text('Retirer ce logement ?'), findsOneWidget);
      expect(server.writes, isEmpty);
      await tapLast(tester, 'Retirer le logement');
      final call = server.writes.single;
      expect(call.method, 'DELETE');
      expect(call.path, contains('lock_version=1'));
      expect(find.text('Logement retiré du brouillon'), findsOneWidget);
    });
  });

  group('documents', () {
    testWidgets('partager une pièce non partagée envoie fichier et nature', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await openTab(tester, 'Documents');
      await tester.tap(shareSwitch('Assurance PNO.pdf'));
      await tester.pumpAndSettle();
      expect(server.bodyOf(server.writesTo('POST', '/documents').single), {
        'stored_file_id': '01a1ef82-0006-7000-8000-000000000005',
        'kind': 'insurance',
      });
      expect(
        find.text('Document partagé avec le propriétaire'),
        findsOneWidget,
      );
    });

    testWidgets('retirer le partage envoie la révocation', (tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await openTab(tester, 'Documents');
      await tester.tap(shareSwitch('Mandat signé.pdf'));
      await tester.pumpAndSettle();
      final call = server.writes.single;
      expect(call.method, 'DELETE');
      expect(call.path, endsWith('/documents/$documentId'));
      expect(
        find.text('Document retiré de l’espace propriétaire'),
        findsOneWidget,
      );
    });

    testWidgets('ajouter un document dépose la pièce sans la partager', (
      tester,
    ) async {
      final server = MandatesApi();
      MandateFilePicker.instance = FakeMandatePicker(
        file: FakePlatformFile('Diagnostic.pdf', pdfBytes()),
      );
      await openMandate(tester, server: server);
      await openTab(tester, 'Documents');
      await tester.tap(find.text('Ajouter un document'));
      await tester.pumpAndSettle();
      expect(server.writesTo('POST', '/documents/library'), hasLength(1));
      expect(server.writesTo('POST', '/documents'), isEmpty);
      expect(
        find.text('Document ajouté, non partagé par défaut'),
        findsOneWidget,
      );
    });

    testWidgets('un dépôt refusé affiche le motif', (tester) async {
      final server = MandatesApi();
      MandateFilePicker.instance = FakeMandatePicker(
        file: FakePlatformFile(
          'Gros.pdf',
          pdfBytes(),
          declaredSize: 20 * 1024 * 1024,
        ),
      );
      await openMandate(tester, server: server);
      await openTab(tester, 'Documents');
      await tester.tap(find.text('Ajouter un document'));
      await tester.pumpAndSettle();
      expect(server.writes, isEmpty);
      expect(find.textContaining('10'), findsWidgets);
    });

    testWidgets('l’onglet Documents sans pièce affiche l’état vide', (
      tester,
    ) async {
      final server = MandatesApi()
        ..library = mandatesFixture('library_empty')
        ..overview = mandatesFixture('mandate_overview_empty')
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandate(tester, server: server, id: draftId);
      await openTab(tester, 'Documents');
      expect(find.text('Aucun document'), findsOneWidget);
    });
  });
}

import 'package:eguardimmo/features/agency/mandates/services/mandate_files_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../documents/support/fake_platform_file.dart';
import 'support/mandate_dates.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

Future<void> chooseSignedFile(WidgetTester tester, String label) async {
  await tester.ensureVisible(pickField(label));
  await tester.tap(pickField(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Mandat signé.pdf').last);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => MandateFilePicker.instance = const MandateFilePicker());

  group('avenant', () {
    Future<MandatesApi> openAmend(WidgetTester tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Modifier les conditions (avenant)');
      return server;
    }

    testWidgets('la feuille reprend les conditions en vigueur', (tester) async {
      await openAmend(tester);
      expect(find.text('Modifier les conditions'), findsOneWidget);
      for (final label in [
        'Commission',
        'Minimum',
        'Effet au',
        'Reversement le',
        'Avenant signé',
      ]) {
        expect(fieldLabel(label), findsOneWidget, reason: label);
      }
      expect(find.text('Enregistrer l’avenant'), findsOneWidget);
      expect(find.text('du mois'), findsOneWidget);
      expect(
        tester.widget<TextField>(sheetFields().at(0)).controller!.text,
        '7',
      );
      expect(
        tester.widget<TextField>(sheetFields().at(2)).controller!.text,
        '5',
      );
    });

    testWidgets('un avenant exige la pièce signée', (tester) async {
      final server = await openAmend(tester);
      await tester.enterText(sheetFields().first, '6,5');
      await tapText(tester, 'Enregistrer l’avenant');
      expect(
        find.text('Joignez l’avenant signé par le mandant.'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets('un avenant sans condition modifiée est refusé', (
      tester,
    ) async {
      final server = await openAmend(tester);
      await chooseSignedFile(tester, 'Avenant signé');
      await tapText(tester, 'Enregistrer l’avenant');
      expect(find.text('Modifiez au moins une condition.'), findsOneWidget);
      expect(server.writes, isEmpty);
    });

    testWidgets('une commission hors bornes est refusée', (tester) async {
      final server = await openAmend(tester);
      await tester.enterText(sheetFields().first, '25');
      await tapText(tester, 'Enregistrer l’avenant');
      expect(
        find.text('La commission doit être comprise entre 0 % et 20 %.'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets('un jour de reversement hors 1 à 28 est refusé', (
      tester,
    ) async {
      final server = await openAmend(tester);
      await tester.enterText(sheetFields().at(2), '31');
      await tapText(tester, 'Enregistrer l’avenant');
      expect(
        find.text('Le jour de reversement doit être compris entre 1 et 28.'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets('l’avenant n’envoie que le taux modifié et la pièce choisie', (
      tester,
    ) async {
      final server = await openAmend(tester);
      await tester.enterText(sheetFields().first, '6,5');
      await chooseSignedFile(tester, 'Avenant signé');
      await tapText(tester, 'Enregistrer l’avenant');
      expect(server.bodyOf(server.writesTo('POST', '/terms').single), {
        'lock_version': 3,
        'effective_on': isoToday(),
        'signed_file_id': libraryFileId,
        'fee_basis_points': 650,
      });
      expect(
        find.text('Avenant enregistré, nouvelle version en vigueur'),
        findsOneWidget,
      );
    });

    testWidgets('le refus du serveur reste affiché dans la feuille', (
      tester,
    ) async {
      final server = MandatesApi()
        ..script['POST /mandates/$activeId/terms'] = [
          mandatesProblem('problem_amendment_signature', 422),
        ];
      await openMandate(tester, server: server);
      await tapText(tester, 'Modifier les conditions (avenant)');
      await tester.enterText(sheetFields().first, '6,5');
      await chooseSignedFile(tester, 'Avenant signé');
      await tapText(tester, 'Enregistrer l’avenant');
      expect(
        find.text('Un avenant d\'honoraires exige l\'avenant signé.'),
        findsOneWidget,
      );
      expect(find.text('Modifier les conditions'), findsOneWidget);
    });

    testWidgets('un fichier déposé depuis le sélecteur est joint à l’avenant', (
      tester,
    ) async {
      MandateFilePicker.instance = FakeMandatePicker(
        file: FakePlatformFile('Avenant signé.pdf', pdfBytes()),
      );
      final server = await openAmend(tester);
      await tester.enterText(sheetFields().first, '6,5');
      await tester.ensureVisible(pickField('Avenant signé'));
      await tester.tap(pickField('Avenant signé'));
      await tester.pumpAndSettle();
      expect(find.text('Pièce signée'), findsOneWidget);
      await tester.tap(find.textContaining('Choisir un fichier'));
      await tester.pumpAndSettle();
      expect(find.text('Avenant signé.pdf'), findsOneWidget);
      await tapText(tester, 'Enregistrer l’avenant');
      final upload = server.writes.first;
      expect(upload.path, endsWith('/documents/files'));
      expect(
        server.bodyOf(
          server.writesTo('POST', '/terms').single,
        )['signed_file_id'],
        uploadedFileId,
      );
    });
  });

  group('activation', () {
    Future<MandatesApi> openDraft(WidgetTester tester) async {
      final server = MandatesApi()
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandate(tester, server: server, id: draftId);
      await tapText(tester, 'Activer le mandat');
      return server;
    }

    testWidgets('la feuille demande la date de signature et le mandat signé', (
      tester,
    ) async {
      await openDraft(tester);
      expect(fieldLabel('Signé le'), findsOneWidget);
      expect(fieldLabel('Mandat signé'), findsOneWidget);
      expect(find.text('Joindre le fichier (facultatif)'), findsOneWidget);
    });

    testWidgets('l’activation sans date n’appelle pas le serveur', (
      tester,
    ) async {
      final server = await openDraft(tester);
      await tapLast(tester, 'Activer le mandat');
      expect(find.text('Indiquez la date de signature.'), findsOneWidget);
      expect(server.writes, isEmpty);
    });

    testWidgets('un brouillon s’active avec sa date de signature', (
      tester,
    ) async {
      final server = await openDraft(tester);
      await pickDate(tester, 'Date de signature');
      await tapLast(tester, 'Activer le mandat');
      expect(server.bodyOf(server.writesTo('POST', '/activate').single), {
        'lock_version': 1,
        'signed_on': isoToday(),
      });
      expect(find.text('Mandat activé'), findsOneWidget);
    });

    testWidgets('le mandat signé joint est envoyé avec la date', (
      tester,
    ) async {
      final server = await openDraft(tester);
      await pickDate(tester, 'Date de signature');
      await chooseSignedFile(tester, 'Mandat signé');
      await tapLast(tester, 'Activer le mandat');
      expect(
        server.bodyOf(
          server.writesTo('POST', '/activate').single,
        )['signed_file_id'],
        libraryFileId,
      );
    });
  });

  group('renouvellement', () {
    testWidgets('la feuille propose 12, 24 et 36 mois avec la nouvelle fin', (
      tester,
    ) async {
      await openMandate(tester);
      await tapText(tester, 'Renouveler le mandat');
      for (final months in ['12 mois', '24 mois', '36 mois']) {
        expect(find.text(months), findsOneWidget, reason: months);
      }
      expect(find.text('Fin actuelle'), findsOneWidget);
      expect(find.text('31 déc. 2028'), findsWidgets);
      expect(find.text('31 déc. 2029'), findsOneWidget);
      await tester.tap(find.text('24 mois'));
      await tester.pumpAndSettle();
      expect(find.text('31 déc. 2030'), findsOneWidget);
    });

    testWidgets(
      'renouveler envoie la durée choisie et annonce la nouvelle fin',
      (tester) async {
        final server = MandatesApi()
          ..afterWrite = mandatesFixture('detail_renewed');
        await openMandate(tester, server: server);
        await tapText(tester, 'Renouveler le mandat');
        await tester.tap(find.text('24 mois'));
        await tester.pumpAndSettle();
        await tapLast(tester, 'Renouveler');
        expect(server.bodyOf(server.writesTo('POST', '/renew').single), {
          'lock_version': 3,
          'months': 24,
        });
        expect(
          find.text('Mandat renouvelé jusqu’au 31 déc. 2030'),
          findsOneWidget,
        );
      },
    );

    testWidgets('un refus du serveur reste affiché dans la feuille', (
      tester,
    ) async {
      final server = MandatesApi()
        ..script['POST /mandates/$activeId/renew'] = [
          mandatesProblem('problem_stale_version', 409),
        ];
      await openMandate(tester, server: server);
      await tapText(tester, 'Renouveler le mandat');
      await tapLast(tester, 'Renouveler');
      expect(find.text('Le mandat a été modifié entre-temps.'), findsOneWidget);
      expect(find.text('Fin actuelle'), findsOneWidget);
    });

    testWidgets('Retour referme la feuille sans rien envoyer', (tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Renouveler le mandat');
      await tapText(tester, 'Retour');
      expect(find.text('Fin actuelle'), findsNothing);
      expect(server.writes, isEmpty);
    });
  });
}

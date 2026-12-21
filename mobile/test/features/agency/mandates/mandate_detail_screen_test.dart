import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/agency/mandates/services/mandate_files_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../documents/support/fake_platform_file.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

void main() {
  tearDown(() => MandateFilePicker.instance = const MandateFilePicker());

  group('fiche', () {
    testWidgets(
      'affiche mandant, période, honoraires, lots, pièces et historique',
      (tester) async {
        await openMandate(tester);
        expect(find.text('SCI Delmas'), findsWidgets);
        expect(find.textContaining('MD-2026-0001'), findsWidgets);
        expect(find.text('7 % du loyer'), findsWidgets);
        expect(find.text('Résidence Roy · LOT-28755'), findsOneWidget);
        expect(find.text('Impayé'), findsOneWidget);
        expect(find.text('Mandat signé.pdf'), findsOneWidget);
        expect(find.text('Mandat signé'), findsOneWidget);
        expect(find.text('Avenant aux honoraires'), findsWidgets);
        expect(find.textContaining('RV-2026-12'), findsWidgets);
      },
    );

    testWidgets('une demande de fin du propriétaire est signalée', (
      tester,
    ) async {
      final server = MandatesApi()
        ..endRequest = mandatesFixture('end_request_pending');
      await openMandate(tester, server: server);
      expect(
        find.textContaining('Le propriétaire demande la fin'),
        findsOneWidget,
      );
      expect(find.textContaining('Je vends mon bien'), findsOneWidget);
      expect(find.text('Écarter la demande'), findsOneWidget);
    });

    testWidgets('sans demande de fin, rien n’est affiché à ce sujet', (
      tester,
    ) async {
      await openMandate(tester);
      expect(find.textContaining('demande la fin'), findsNothing);
    });

    testWidgets('une fiche introuvable propose de réessayer', (tester) async {
      final server = MandatesApi()
        ..script['GET /mandates/$activeId'] = [networkFailure()];
      await openMandate(tester, server: server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapText(tester, 'Réessayer');
      expect(find.text('Suspendre'), findsOneWidget);
    });

    testWidgets('un historique en panne n’empêche pas d’afficher la fiche', (
      tester,
    ) async {
      final server = MandatesApi()
        ..script['GET /reporting/mandates/$activeId'] = [networkFailure()];
      await openMandate(tester, server: server);
      expect(find.text('Suspendre'), findsOneWidget);
      expect(find.text('Réessayer'), findsWidgets);
    });

    testWidgets('un comptable consulte sans voir aucune action d’écriture', (
      tester,
    ) async {
      final server = MandatesApi()..roles = 'agency/roles_accountant';
      await openMandate(tester, server: server);
      expect(find.textContaining('Lecture seule'), findsOneWidget);
      expect(find.text('Suspendre'), findsNothing);
      expect(find.text('Mettre fin au mandat'), findsNothing);
      expect(find.text('Partager une pièce'), findsNothing);
      expect(find.text('Ajouter un bien'), findsNothing);
    });

    testWidgets('la fiche tient à 320 px sans débordement', (tester) async {
      await openMandate(tester, size: const Size(320, 4200), textScale: 1.3);
      expect(tester.takeException(), isNull);
      expect(find.text('Suspendre'), findsOneWidget);
    });
  });

  group('suspension, reprise, archivage', () {
    testWidgets('suspendre demande confirmation puis envoie la lock_version', (
      tester,
    ) async {
      final server = MandatesApi()
        ..afterWrite = mandatesFixture('detail_suspended');
      await openMandate(tester, server: server);
      await tapText(tester, 'Suspendre');
      expect(find.text('Suspendre ce mandat ?'), findsOneWidget);
      expect(server.writes, isEmpty);
      await tapText(tester, 'Suspendre le mandat');
      expect(server.bodyOf(server.writesTo('POST', '/suspend').single), {
        'lock_version': 3,
      });
      expect(find.text('Mandat suspendu.'), findsOneWidget);
      expect(find.text('Reprendre le mandat'), findsOneWidget);
    });

    testWidgets('renoncer à la confirmation n’envoie rien', (tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Suspendre');
      await tapText(tester, 'Revenir');
      expect(server.writes, isEmpty);
    });

    testWidgets('un conflit de version affiche le refus et relit la fiche', (
      tester,
    ) async {
      final server = MandatesApi()
        ..script['POST /mandates/$activeId/suspend'] = [
          mandatesProblem('problem_stale_version', 409),
        ];
      await openMandate(tester, server: server);
      server.detail = mandatesFixture('detail_suspended');
      await tapText(tester, 'Suspendre');
      await tapText(tester, 'Suspendre le mandat');
      expect(find.textContaining('modifié'), findsWidgets);
      expect(find.text('Mandat suspendu.'), findsNothing);
      expect(find.text('Reprendre le mandat'), findsOneWidget);
    });

    testWidgets('un mandat suspendu se reprend', (tester) async {
      final server = MandatesApi()
        ..detail = mandatesFixture('detail_suspended');
      await openMandate(tester, server: server);
      await tapText(tester, 'Reprendre le mandat');
      await tapLast(tester, 'Reprendre le mandat');
      expect(server.writesTo('POST', '/resume'), hasLength(1));
      expect(find.text('Mandat repris.'), findsOneWidget);
    });

    testWidgets('un mandat archivé se restaure', (tester) async {
      final server = MandatesApi()
        ..detail = mandatesFixture('detail_archived')
        ..mandateId = archivedId;
      await openMandate(tester, server: server, id: archivedId);
      expect(find.text('Archivé'), findsWidgets);
      await tapText(tester, 'Restaurer le mandat');
      await tapLast(tester, 'Restaurer le mandat');
      expect(server.writesTo('DELETE', '/archive'), hasLength(1));
    });
  });

  group('fin de mandat', () {
    Future<void> fillTermination(WidgetTester tester) async {
      await tapText(tester, 'Mettre fin au mandat');
      await pickToday(tester);
      await pickToday(tester);
      await tester.enterText(sheetFields().first, 'Vente du bien');
      await tester.pumpAndSettle();
    }

    testWidgets('la saisie incomplète est refusée sans appel serveur', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Mettre fin au mandat');
      await tapText(tester, 'Voir l’aperçu de la clôture');
      expect(
        find.text('Indiquez la date du préavis et celle de fin.'),
        findsOneWidget,
      );
      expect(
        server.reads.where((c) => c.path.contains('termination')),
        isEmpty,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets(
      'l’aperçu est lu au serveur et rien n’est envoyé avant confirmation',
      (tester) async {
        final server = MandatesApi();
        await openMandate(tester, server: server);
        await fillTermination(tester);
        await tapText(tester, 'Voir l’aperçu de la clôture');
        expect(find.text('Clôture du mandat'), findsOneWidget);
        expect(find.text('Impayés des locataires'), findsOneWidget);
        expect(find.text('Confirmer la fin du mandat'), findsOneWidget);
        final preview = server.reads.singleWhere(
          (c) => c.path.endsWith('/termination-preview'),
        );
        final today = Formatters.isoDate(DateTime.now());
        expect(preview.query, {
          'notice_given_on': today,
          'effective_on': today,
        });
        expect(server.writes, isEmpty);
      },
    );

    testWidgets('revenir de l’aperçu n’envoie rien', (tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await fillTermination(tester);
      await tapText(tester, 'Voir l’aperçu de la clôture');
      await tapText(tester, 'Revenir');
      expect(server.writes, isEmpty);
    });

    testWidgets('confirmer envoie la fin de mandat avec la lock_version', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await fillTermination(tester);
      await tapText(tester, 'Voir l’aperçu de la clôture');
      await tapText(tester, 'Confirmer la fin du mandat');
      final body = server.bodyOf(server.writesTo('POST', '/terminate').single);
      final today = Formatters.isoDate(DateTime.now());
      expect(body, {
        'lock_version': 3,
        'notice_given_on': today,
        'effective_on': today,
        'reason': 'Vente du bien',
        'amicable': false,
      });
      expect(find.text('Fin de mandat enregistrée.'), findsOneWidget);
    });

    testWidgets('un aperçu en panne ne permet pas de confirmer', (
      tester,
    ) async {
      final server = MandatesApi()
        ..script['GET /reporting/mandates/$activeId/termination-preview'] = [
          networkFailure(),
        ];
      await openMandate(tester, server: server);
      await fillTermination(tester);
      await tapText(tester, 'Voir l’aperçu de la clôture');
      expect(find.text('Réessayer'), findsWidgets);
      final confirm = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.text('Confirmer la fin du mandat'),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(confirm, isNotNull);
      await tester.tap(
        find.text('Confirmer la fin du mandat'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(server.writes, isEmpty);
    });
  });

  group('demande de fin, lots et pièces', () {
    testWidgets('écarter la demande envoie la réponse au propriétaire', (
      tester,
    ) async {
      final server = MandatesApi()
        ..endRequest = mandatesFixture('end_request_pending');
      await openMandate(tester, server: server);
      server.endRequest = mandatesFixture('end_request_dismissed');
      await tapText(tester, 'Écarter la demande');
      await tester.enterText(sheetFields().first, 'Préavis en cours');
      await tapText(tester, 'Continuer');
      await tapLast(tester, 'Écarter la demande');
      expect(server.bodyOf(server.writesTo('POST', '/dismiss').single), {
        'note': 'Préavis en cours',
      });
      expect(find.text('Demande écartée.'), findsOneWidget);
      expect(
        find.textContaining('Le propriétaire demande la fin'),
        findsNothing,
      );
    });

    testWidgets('mettre fin à la couverture d’un lot envoie la date', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Mettre fin à la couverture');
      await pickToday(tester);
      await tapText(tester, 'Continuer');
      await tapText(tester, 'Confirmer la fin de couverture');
      final call = server.writesTo('POST', '/end').single;
      expect(call.path, endsWith('/units/$lineId/end'));
      expect(server.bodyOf(call)['lock_version'], 3);
    });

    testWidgets('ajouter un bien passe par la recherche puis la confirmation', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Ajouter un bien');
      await tapText(tester, 'Résidence Roy · LOT-28756');
      await tapText(tester, 'Ajouter le bien');
      expect(server.bodyOf(server.writesTo('POST', '/units').single), {
        'lock_version': 3,
        'unit_id': secondUnitId,
      });
    });

    testWidgets('retirer un lot est réservé au brouillon', (tester) async {
      final server = MandatesApi()
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandate(tester, server: server, id: draftId);
      expect(find.text('Mettre fin à la couverture'), findsNothing);
      await tapText(tester, 'Retirer du brouillon');
      await tapLast(tester, 'Retirer le bien');
      final call = server.writes.single;
      expect(call.method, 'DELETE');
      expect(call.path, contains('lock_version=1'));
    });

    testWidgets('partager une pièce déposée envoie fichier et nature', (
      tester,
    ) async {
      final server = MandatesApi();
      MandateFilePicker.instance = FakeMandatePicker(
        file: FakePlatformFile('Diagnostic.pdf', pdfBytes()),
      );
      await openMandate(tester, server: server);
      await tapText(tester, 'Partager une pièce');
      await tapText(tester, 'Diagnostic');
      await tapText(tester, 'Choisir un fichier');
      expect(find.text('Avenant signé.pdf'), findsOneWidget);
      await tapText(tester, 'Continuer');
      await tapLast(tester, 'Partager la pièce');
      final upload = server.writes.first;
      expect(upload.path, '/org/${agencyOrgIdForTests()}/documents/files');
      expect(server.bodyOf(server.writesTo('POST', '/documents').single), {
        'stored_file_id': uploadedFileId,
        'kind': 'diagnostic',
      });
      expect(find.text('Pièce partagée.'), findsOneWidget);
    });

    testWidgets(
      'une pièce de la bibliothèque encore en analyse n’est pas proposée',
      (tester) async {
        await openMandate(tester);
        await tapText(tester, 'Partager une pièce');
        expect(find.text('Mandat signé.pdf'), findsWidgets);
        expect(find.text('Avenant en analyse.pdf'), findsNothing);
      },
    );

    testWidgets('retirer le partage demande confirmation', (tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Retirer le partage');
      expect(server.writes, isEmpty);
      await tapLast(tester, 'Retirer le partage');
      final call = server.writes.single;
      expect(call.method, 'DELETE');
      expect(call.path, endsWith('/documents/$documentId'));
    });
  });

  group('avenant, activation, renouvellement', () {
    testWidgets('un avenant sans condition modifiée est refusé', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tester.tap(find.widgetWithText(TextButton, 'Avenant'));
      await tester.pumpAndSettle();
      await pickToday(tester);
      await tapText(tester, 'Choisir');
      await tapText(tester, 'Continuer');
      expect(find.text('Modifiez au moins une condition.'), findsOneWidget);
      expect(server.writes, isEmpty);
    });

    testWidgets('un avenant exige la pièce signée', (tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tester.tap(find.widgetWithText(TextButton, 'Avenant'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Continuer');
      expect(
        find.text('Joignez l’avenant signé par le mandant.'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets('l’avenant n’envoie que le taux modifié et la pièce choisie', (
      tester,
    ) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tester.tap(find.widgetWithText(TextButton, 'Avenant'));
      await tester.pumpAndSettle();
      await pickToday(tester);
      await tapText(tester, 'Choisir');
      await tester.enterText(sheetFields().first, '6,5');
      await tester.pumpAndSettle();
      await tapText(tester, 'Continuer');
      await tapText(tester, 'Enregistrer l’avenant');
      final body = server.bodyOf(server.writesTo('POST', '/terms').single);
      expect(body['fee_basis_points'], 650);
      expect(body['signed_file_id'], libraryFileId);
      expect(body.containsKey('payout_day'), isFalse);
      expect(find.text('Avenant enregistré.'), findsOneWidget);
    });

    testWidgets('un brouillon s’active avec sa date de signature', (
      tester,
    ) async {
      final server = MandatesApi()
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandate(tester, server: server, id: draftId);
      await tapText(tester, 'Activer le mandat');
      await pickToday(tester);
      await tapText(tester, 'Continuer');
      await tapLast(tester, 'Activer le mandat');
      final body = server.bodyOf(server.writesTo('POST', '/activate').single);
      expect(body['lock_version'], 1);
      expect(body['signed_on'], Formatters.isoDate(DateTime.now()));
      expect(body.containsKey('signed_file_id'), isFalse);
    });

    testWidgets('l’activation sans date n’appelle pas le serveur', (
      tester,
    ) async {
      final server = MandatesApi()
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandate(tester, server: server, id: draftId);
      await tapText(tester, 'Activer le mandat');
      await tapText(tester, 'Continuer');
      expect(find.text('Indiquez la date de signature.'), findsOneWidget);
      expect(server.writes, isEmpty);
    });

    testWidgets('renouveler contrôle la durée avant d’envoyer', (tester) async {
      final server = MandatesApi();
      await openMandate(tester, server: server);
      await tapText(tester, 'Renouveler');
      await tester.enterText(sheetFields().first, '130');
      await tapText(tester, 'Continuer');
      expect(find.text('Indiquez une durée de 1 à 120 mois.'), findsOneWidget);
      await tester.enterText(sheetFields().first, '24');
      await tapText(tester, 'Continuer');
      await tapLast(tester, 'Renouveler le mandat');
      expect(server.bodyOf(server.writesTo('POST', '/renew').single), {
        'lock_version': 3,
        'months': 24,
      });
    });
  });
}

String agencyOrgIdForTests() => '0193d2a0-0000-7000-8000-0000000000aa';

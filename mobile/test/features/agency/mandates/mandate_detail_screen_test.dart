import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/kit/kit_controls.dart';
import 'package:eguardimmo/features/agency/mandates/services/mandate_files_service.dart';
import 'package:eguardimmo/features/agency/mandates/widgets/mandate_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

Finder shareSwitch(String name) => find.byWidgetPredicate(
  (widget) =>
      widget is KitSwitch &&
      widget.label == 'Partager $name avec le propriétaire',
);

Future<void> openTab(WidgetTester tester, String label) async {
  final tab = find.descendant(
    of: find.byType(MandateTabs),
    matching: find.text(label),
  );
  await tester.ensureVisible(tab);
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => MandateFilePicker.instance = const MandateFilePicker());

  group('en-tête et conditions', () {
    testWidgets('affiche statut, propriétaire, période et signature', (
      tester,
    ) async {
      await openMandate(tester);
      expect(find.text('Mandat'), findsOneWidget);
      expect(find.text('Actif'), findsOneWidget);
      expect(find.text('MD-2026-0001'), findsOneWidget);
      expect(find.text('SCI Delmas'), findsOneWidget);
      expect(find.text('Propriétaire · mandant'), findsOneWidget);
      expect(find.text('1 janv. 2026 → 31 déc. 2028'), findsOneWidget);
      expect(find.text('1 janv. 2026'), findsOneWidget);
      expect(find.text('12 mois · préavis 3 mois'), findsOneWidget);
    });

    testWidgets(
      'l’onglet Conditions liste les honoraires de la version en vigueur',
      (tester) async {
        await openMandate(tester);
        for (final label in [
          'Commission de gestion',
          'Calculée sur',
          'Minimum mensuel',
          'Taxe',
          'Mise en location',
          'Reversement au propriétaire',
          'Travaux sans accord jusqu’à',
          'Honoraires de travaux',
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        expect(find.text('7,00 %'), findsOneWidget);
        expect(find.text('Loyer'), findsOneWidget);
        expect(find.text('Le 5 du mois'), findsOneWidget);
        expect(find.text('Hors taxes'), findsOneWidget);
      },
    );

    testWidgets(
      'Gestion du mandat propose avenant, renouvellement, suspension et fin',
      (tester) async {
        await openMandate(tester);
        expect(find.text('Gestion du mandat'), findsOneWidget);
        expect(find.text('Modifier les conditions (avenant)'), findsOneWidget);
        expect(find.text('Renouveler le mandat'), findsOneWidget);
        expect(find.text('Suspendre le mandat'), findsOneWidget);
        expect(find.text('Mettre fin au mandat'), findsOneWidget);
      },
    );

    testWidgets('un mandat suspendu propose de reprendre', (tester) async {
      final server = MandatesApi()
        ..detail = mandatesFixture('detail_suspended');
      await openMandate(tester, server: server);
      expect(find.text('Suspendu'), findsOneWidget);
      expect(find.text('Reprendre le mandat'), findsOneWidget);
      expect(find.text('Suspendre le mandat'), findsNothing);
    });

    testWidgets('un mandat archivé n’offre que la restauration', (
      tester,
    ) async {
      final server = MandatesApi()
        ..mandateId = archivedId
        ..detail = mandatesFixture('detail_archived');
      await openMandate(tester, server: server, id: archivedId);
      expect(find.text('Archivé'), findsOneWidget);
      expect(find.text('Restaurer le mandat'), findsOneWidget);
      expect(find.text('Suspendre le mandat'), findsNothing);
      expect(find.text('Ajouter un logement'), findsNothing);
    });

    testWidgets('un brouillon propose activation, modification et archivage', (
      tester,
    ) async {
      final server = MandatesApi()
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandate(tester, server: server, id: draftId);
      expect(find.text('Brouillon'), findsOneWidget);
      expect(find.text('Activer le mandat'), findsOneWidget);
      expect(find.text('Modifier le brouillon'), findsOneWidget);
      expect(find.text('Archiver le brouillon'), findsOneWidget);
      expect(find.text('Renouveler le mandat'), findsNothing);
    });

    testWidgets('toucher le propriétaire ouvre sa fiche', (tester) async {
      final (app, _) = await openMandate(tester);
      await tester.tap(find.text('SCI Delmas'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyMandants);
    });
  });

  group('demande de fin', () {
    testWidgets('une demande de fin du propriétaire est signalée', (
      tester,
    ) async {
      final server = MandatesApi()
        ..endRequest = mandatesFixture('end_request_pending');
      await openMandate(tester, server: server);
      expect(
        find.text('Le propriétaire demande la fin du mandat'),
        findsOneWidget,
      );
      expect(
        find.text('Reçue le 10 déc. 2026 · « Je vends mon bien »'),
        findsOneWidget,
      );
      expect(find.text('Classer sans suite'), findsOneWidget);
      expect(find.text('Mettre fin'), findsOneWidget);
    });

    testWidgets('sans demande de fin, rien n’est affiché à ce sujet', (
      tester,
    ) async {
      await openMandate(tester);
      expect(find.textContaining('demande la fin'), findsNothing);
    });

    testWidgets('classer sans suite envoie la réponse puis annonce', (
      tester,
    ) async {
      final server = MandatesApi()
        ..endRequest = mandatesFixture('end_request_pending');
      await openMandate(tester, server: server);
      server.endRequest = mandatesFixture('end_request_dismissed');
      await tapText(tester, 'Classer sans suite');
      expect(
        server.bodyOf(server.writesTo('POST', '/dismiss').single),
        <String, Object?>{},
      );
      expect(find.text('Demande classée sans suite'), findsOneWidget);
      expect(find.textContaining('demande la fin'), findsNothing);
    });

    testWidgets('Mettre fin sur la demande ouvre la feuille de fin', (
      tester,
    ) async {
      final server = MandatesApi()
        ..endRequest = mandatesFixture('end_request_pending');
      await openMandate(tester, server: server);
      await tester.tap(find.text('Mettre fin'));
      await tester.pumpAndSettle();
      expect(fieldLabel('Préavis donné le'), findsOneWidget);
      expect(server.writes, isEmpty);
    });
  });

  group('onglets', () {
    testWidgets('Logements affiche le lot, le loyer et l’ajout', (
      tester,
    ) async {
      await openMandate(tester);
      await openTab(tester, 'Logements');
      expect(find.text('Résidence Roy'), findsOneWidget);
      expect(find.text('LOT-28755 · depuis le 1 janv. 2026'), findsOneWidget);
      expect(find.textContaining('850,00'), findsOneWidget);
      expect(
        find.text('Dernier logement : mettez fin au mandat'),
        findsOneWidget,
      );
      expect(find.text('Ajouter un logement'), findsOneWidget);
    });

    testWidgets('Documents affiche pièces, interrupteurs et pied d’ajout', (
      tester,
    ) async {
      final server = MandatesApi()
        ..library = mandatesFixture('library_pending');
      await openMandate(tester, server: server);
      await openTab(tester, 'Documents');
      expect(find.text('Mandat signé.pdf'), findsOneWidget);
      expect(find.text('Assurance PNO.pdf'), findsOneWidget);
      expect(find.text('Avenant en analyse.pdf'), findsOneWidget);
      expect(find.text('Mandat · 2 janv. 2026'), findsOneWidget);
      expect(find.text('Assurance · 2 févr. 2026'), findsOneWidget);
      expect(find.text('Mandat · analyse en cours'), findsOneWidget);
      expect(find.text('Ajouter un document'), findsOneWidget);
      expect(
        tester.widget<KitSwitch>(shareSwitch('Mandat signé.pdf')).value,
        isTrue,
      );
      expect(
        tester.widget<KitSwitch>(shareSwitch('Assurance PNO.pdf')).value,
        isFalse,
      );
      expect(
        tester
            .widget<KitSwitch>(shareSwitch('Avenant en analyse.pdf'))
            .onChanged,
        isNull,
      );
    });

    testWidgets('Historique affiche versions des conditions et événements', (
      tester,
    ) async {
      await openMandate(tester);
      await openTab(tester, 'Historique');
      expect(find.text('Versions des conditions'), findsOneWidget);
      expect(find.text('Avenant n°1 · 7,00 %'), findsOneWidget);
      expect(find.text('Version initiale · 8,00 %'), findsOneWidget);
      expect(
        find.textContaining('Du 1 juil. 2026 · en vigueur'),
        findsOneWidget,
      );
      expect(find.text('Événements'), findsOneWidget);
      expect(find.text('Mandat signé'), findsOneWidget);
      expect(find.text('Avenant aux honoraires'), findsOneWidget);
      expect(find.text('Reversement exécuté'), findsOneWidget);
      expect(find.textContaining('RV-2026-12'), findsOneWidget);
    });

    testWidgets('un historique en panne n’empêche pas d’afficher la fiche', (
      tester,
    ) async {
      final server = MandatesApi()
        ..script['GET /reporting/mandates/$activeId'] = [networkFailure()];
      await openMandate(tester, server: server);
      expect(find.text('Suspendre le mandat'), findsOneWidget);
      await openTab(tester, 'Historique');
      expect(find.text('Avenant n°1 · 7,00 %'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapText(tester, 'Réessayer');
      expect(find.text('Reversement exécuté'), findsOneWidget);
    });
  });

  group('états', () {
    testWidgets('une fiche introuvable propose de réessayer', (tester) async {
      final server = MandatesApi()
        ..script['GET /mandates/$activeId'] = [networkFailure()];
      await openMandate(tester, server: server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapText(tester, 'Réessayer');
      expect(find.text('Suspendre le mandat'), findsOneWidget);
    });

    testWidgets('un comptable consulte sans voir aucune action d’écriture', (
      tester,
    ) async {
      final server = MandatesApi()..roles = 'agency/roles_accountant';
      await openMandate(tester, server: server);
      expect(find.text('SCI Delmas'), findsOneWidget);
      expect(find.text('Gestion du mandat'), findsNothing);
      expect(find.text('Suspendre le mandat'), findsNothing);
      expect(find.text('Mettre fin au mandat'), findsNothing);
      await openTab(tester, 'Logements');
      expect(find.text('Ajouter un logement'), findsNothing);
      expect(find.textContaining('mettez fin au mandat'), findsNothing);
      await openTab(tester, 'Documents');
      expect(find.text('Ajouter un document'), findsNothing);
    });

    testWidgets('la fiche tient à 320 px à 200 % sur chaque onglet', (
      tester,
    ) async {
      await openMandate(tester, size: const Size(320, 3000), textScale: 2);
      expect(tester.takeException(), isNull);
      for (final label in ['Logements', 'Documents', 'Historique']) {
        await openTab(tester, label);
        expect(tester.takeException(), isNull, reason: label);
      }
    });
  });

  group('suspension, reprise, archivage', () {
    testWidgets('suspendre envoie la lock_version et annonce', (tester) async {
      final server = MandatesApi()
        ..afterWrite = mandatesFixture('detail_suspended');
      await openMandate(tester, server: server);
      await tapText(tester, 'Suspendre le mandat');
      expect(server.bodyOf(server.writesTo('POST', '/suspend').single), {
        'lock_version': 3,
      });
      expect(
        find.text(
          'Mandat suspendu : plus de reversement ni de nouvelle location',
        ),
        findsOneWidget,
      );
      expect(find.text('Reprendre le mandat'), findsOneWidget);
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
      await tapText(tester, 'Suspendre le mandat');
      expect(find.textContaining('modifié'), findsWidgets);
      expect(find.text('Reprendre le mandat'), findsOneWidget);
    });

    testWidgets('un mandat suspendu se reprend', (tester) async {
      final server = MandatesApi()
        ..detail = mandatesFixture('detail_suspended');
      await openMandate(tester, server: server);
      await tapText(tester, 'Reprendre le mandat');
      expect(server.bodyOf(server.writesTo('POST', '/resume').single), {
        'lock_version': 4,
      });
      expect(find.text('Mandat repris'), findsOneWidget);
    });

    testWidgets('un mandat archivé se restaure', (tester) async {
      final server = MandatesApi()
        ..detail = mandatesFixture('detail_archived')
        ..mandateId = archivedId;
      await openMandate(tester, server: server, id: archivedId);
      await tapText(tester, 'Restaurer le mandat');
      expect(server.writesTo('DELETE', '/archive'), hasLength(1));
      expect(find.text('Mandat restauré'), findsOneWidget);
    });

    testWidgets('archiver demande confirmation puis classe le mandat', (
      tester,
    ) async {
      final server = MandatesApi()
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandate(tester, server: server, id: draftId);
      await tapText(tester, 'Archiver le brouillon');
      expect(find.text('Archiver ce mandat ?'), findsOneWidget);
      expect(server.writes, isEmpty);
      await tapLast(tester, 'Archiver le mandat');
      expect(server.writesTo('POST', '/archive'), hasLength(1));
      expect(find.text('Mandat archivé'), findsOneWidget);
    });

    testWidgets('renoncer à l’archivage n’envoie rien', (tester) async {
      final server = MandatesApi()
        ..mandateId = draftId
        ..detail = mandatesFixture('detail_draft');
      await openMandate(tester, server: server, id: draftId);
      await tapText(tester, 'Archiver le brouillon');
      await tester.tapAt(const Offset(195, 40));
      await tester.pumpAndSettle();
      expect(server.writes, isEmpty);
    });
  });
}

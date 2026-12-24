import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import 'credit_notes_support.dart';
import 'invoicing_fixtures.dart';
import 'invoicing_screens_harness.dart';

void main() {
  group('avoirs : contenu', () {
    testWidgets('indicateurs, carte, motif et facture d’origine à 320 px', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(gross: 9000),
      );
      expect(tester.takeException()?.toString(), isNull);
      expect(find.text('Avoirs'), findsOneWidget);
      expect(find.text('Résultats'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Total crédité TTC'), findsOneWidget);
      expect(find.text(const Money(9000, 'EUR').text), findsWidgets);
      expect(find.text('AV-2026-0001'), findsOneWidget);
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('Partiel'), findsOneWidget);
      expect(find.text('Émis'), findsOneWidget);
      expect(find.text('Montant TTC'), findsOneWidget);
      expect(find.text('Remise commerciale'), findsOneWidget);
      expect(find.text('Facture d’origine'), findsOneWidget);
      expect(find.text('F-2026-0001'), findsOneWidget);
      expect(find.textContaining('Émis le'), findsOneWidget);
      expect(find.byTooltip('Voir l’avoir'), findsOneWidget);
      expect(find.byTooltip('Filtrer les avoirs'), findsOneWidget);
      expect(find.byTooltip('Nouvel avoir'), findsOneWidget);
    });

    testWidgets('avoir égal à la facture : type Total, envoi signalé', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(sentAt: '2026-12-03T08:00:00+00:00'),
      );
      expect(find.text('Total'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics && w.properties.label == 'Envoyé au destinataire',
        ),
        findsOneWidget,
      );
    });

    testWidgets('texte à 200 % sans débordement', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(),
        textScale: 2,
      );
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('liste vide : message centré', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: InvoicingApi(),
      );
      expect(find.text('Aucun avoir trouvé'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou vos filtres.'),
        findsOneWidget,
      );
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('erreur du serveur : message et reprise', (tester) async {
      final server = creditNotesApi();
      server.before = (call) =>
          call.path == '$base/invoices/overview' &&
              call.query?['state'] == 'credit_note'
          ? problem(500, 'server_error', 'Service indisponible.')
          : null;
      await openInvoicing(tester, MoneyRoutes.creditNotes, server: server);
      expect(find.text('Réessayer'), findsOneWidget);
      server.before = null;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('AV-2026-0001'), findsOneWidget);
    });

    testWidgets('lecture seule : ni création ni envoi', (tester) async {
      final server = creditNotesApi()..roles = rolesJson(credit: 'read');
      await openInvoicing(tester, MoneyRoutes.creditNotes, server: server);
      expect(find.byTooltip('Nouvel avoir'), findsNothing);
      await openRowMenu(tester, 'AV-2026-0001');
      expect(find.text('Voir l’avoir'), findsWidgets);
      expect(find.text('Envoyer par e-mail'), findsNothing);
    });
  });

  group('avoirs : recherche et filtres', () {
    testWidgets('recherche locale : aucun résultat puis retour', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(),
      );
      final before = opened.app.api.calls.length;
      await tester.enterText(inputByHint(searchCreditNotes), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucun avoir trouvé'), findsOneWidget);
      await tester.enterText(inputByHint(searchCreditNotes), 'f-2026-0001');
      await tester.pumpAndSettle();
      expect(find.text('AV-2026-0001'), findsOneWidget);
      expect(opened.app.api.calls.length, before);
    });

    testWidgets('feuille de filtres : type Partiel masque un avoir total', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(),
      );
      await tester.tap(find.byTooltip('Filtrer les avoirs'));
      await tester.pumpAndSettle();
      expect(find.text('Type d’avoir'), findsOneWidget);
      expect(find.text('Envoi au destinataire'), findsOneWidget);
      expect(find.text('Tri par date d’émission'), findsOneWidget);
      await tester.tap(find.text('Partiel'));
      await tester.pump();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('Aucun avoir trouvé'), findsOneWidget);
      expect(find.byTooltip('Filtrer les avoirs (1 actifs)'), findsOneWidget);
      await tester.tap(find.byTooltip('Filtrer les avoirs (1 actifs)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Réinitialiser'));
      await tester.pump();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('AV-2026-0001'), findsOneWidget);
    });
  });

  group('avoirs : actions et navigation', () {
    testWidgets('la carte ouvre la fiche de l’avoir', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(),
      );
      await tester.tap(find.text('AV-2026-0001'));
      await tester.pumpAndSettle();
      expect(find.text('Lignes créditées'), findsOneWidget);
    });

    testWidgets('la facture d’origine ouvre la fiche facture', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(),
      );
      await tester.tap(find.text('F-2026-0001'));
      await tester.pumpAndSettle();
      expect(find.text('Lignes'), findsOneWidget);
    });

    testWidgets('« Nouvel avoir » ouvre le formulaire', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(),
      );
      await tester.tap(find.byTooltip('Nouvel avoir'));
      await tester.pumpAndSettle();
      expect(find.text('Nouvel avoir'), findsOneWidget);
      expect(find.text('Facture à créditer *'), findsOneWidget);
    });

    testWidgets('menu : les quatre actions', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(),
      );
      await openRowMenu(tester, 'AV-2026-0001');
      for (final label in [
        'Voir l’avoir',
        'Voir la facture d’origine',
        'Télécharger le PDF',
        'Envoyer par e-mail',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('PDF : demandé au serveur depuis le menu', (tester) async {
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(),
      );
      await openRowMenu(tester, 'AV-2026-0001');
      await openPdf(
        tester,
        opened.app,
        () => tester.tap(find.text('Télécharger le PDF')),
        '$base/invoices/$creditNoteId/pdf',
      );
    });

    testWidgets('menu : la facture d’origine s’ouvre', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(),
      );
      await openRowMenu(tester, 'AV-2026-0001');
      await tester.tap(find.text('Voir la facture d’origine'));
      await tester.pumpAndSettle();
      expect(find.text('Lignes'), findsOneWidget);
    });

    testWidgets('envoi : confirmation, POST sans corps, toast', (tester) async {
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(onWrite: (call) => <String, Object?>{}),
      );
      await openRowMenu(tester, 'AV-2026-0001');
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      expect(find.text('Envoyer l’avoir'), findsOneWidget);
      await tester.tap(find.text('Retour'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
      await openRowMenu(tester, 'AV-2026-0001');
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$creditNoteId/send');
      expect(post.body, isNull);
      expect(
        find.text('Avoir AV-2026-0001 envoyé à Camille Hernandez'),
        findsOneWidget,
      );
    });

    testWidgets('envoi refusé : message du serveur', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: creditNotesApi(
          onWrite: (call) =>
              problem(422, 'invoice_party_no_email', 'Aucune adresse e-mail.'),
        ),
      );
      await openRowMenu(tester, 'AV-2026-0001');
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      expect(find.text('Aucune adresse e-mail.'), findsOneWidget);
    });
  });
}

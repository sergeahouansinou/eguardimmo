import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/money/invoicing/invoicing_route_names.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import 'credit_notes_support.dart';
import 'invoicing_fixtures.dart';
import 'invoicing_screens_harness.dart';

const _args = ResourceArgs(creditNoteId);

void main() {
  group('fiche avoir : contenu', () {
    testWidgets('cartouche, lignes, montants, imputation et pied à 320 px', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: _args,
        server: creditNotesApi(),
      );
      expect(tester.takeException()?.toString(), isNull);
      expect(find.text('Avoir'), findsOneWidget);
      expect(find.text('AV-2026-0001'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Émis'), findsOneWidget);
      expect(find.text('Émis le'), findsOneWidget);
      expect(find.text('Facture d’origine'), findsWidgets);
      expect(find.text('F-2026-0001'), findsWidgets);
      expect(find.text('Envoi au destinataire'), findsOneWidget);
      expect(find.text('Non envoyé'), findsOneWidget);
      expect(find.text('Motif'), findsOneWidget);
      expect(find.text('Remise commerciale'), findsOneWidget);
      expect(find.text('Lignes créditées'), findsOneWidget);
      await scrollToFinder(tester, find.text('Imputation'));
      expect(find.text('Montant crédité'), findsOneWidget);
      expect(find.text('Total HT'), findsOneWidget);
      expect(find.text('Total TVA'), findsOneWidget);
      expect(find.text('Total TTC'), findsOneWidget);
      expect(find.text('Facture F-2026-0001 · TTC'), findsOneWidget);
      expect(find.text('Avoirs émis (dont celui-ci)'), findsOneWidget);
      expect(find.text('−${const Money(24000, 'EUR').text}'), findsWidgets);
      expect(find.text('Règlements reçus'), findsOneWidget);
      expect(find.text('Reste dû sur la facture'), findsOneWidget);
      expect(find.textContaining('Un avoir émis est figé'), findsOneWidget);
      expect(find.text('Envoyer par e-mail'), findsOneWidget);
      expect(find.text('Télécharger le PDF'), findsOneWidget);
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('texte à 200 % sans débordement', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: _args,
        server: creditNotesApi(),
        textScale: 2,
      );
      await scrollToFinder(tester, find.text('Imputation'));
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('déjà envoyé : « Renvoyer par e-mail »', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: _args,
        server: creditNotesApi(sentAt: '2026-12-03T08:00:00+00:00'),
      );
      expect(find.text('Renvoyer par e-mail'), findsOneWidget);
      expect(find.text('Non envoyé'), findsNothing);
    });

    testWidgets('lecture seule : pas d’envoi, PDF conservé', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: _args,
        server: creditNotesApi()..roles = rolesJson(credit: 'read'),
      );
      expect(find.text('Envoyer par e-mail'), findsNothing);
      expect(find.text('Télécharger le PDF'), findsOneWidget);
    });

    testWidgets('introuvable : message et reprise', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: const ResourceArgs(draftId),
        server: creditNotesApi(),
      );
      expect(find.text('Réessayer'), findsOneWidget);
      expect(tester.takeException()?.toString(), isNull);
    });
  });

  group('fiche avoir : actions', () {
    testWidgets('envoi : confirmation, POST sans corps, toast', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: _args,
        server: creditNotesApi(onWrite: (call) => <String, Object?>{}),
      );
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      expect(find.text('Envoyer l’avoir'), findsOneWidget);
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$creditNoteId/send');
      expect(post.body, isNull);
      expect(find.text('Avoir envoyé à Camille Hernandez'), findsOneWidget);
    });

    testWidgets('envoi refusé : message dans la fiche', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: _args,
        server: creditNotesApi(
          onWrite: (call) =>
              problem(422, 'invoice_party_no_email', 'Aucune adresse e-mail.'),
        ),
      );
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      await scrollToFinder(tester, find.text('Aucune adresse e-mail.'));
      expect(find.text('Aucune adresse e-mail.'), findsOneWidget);
    });

    testWidgets('annuler la confirmation : aucune écriture', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: _args,
        server: creditNotesApi(onWrite: (call) => <String, Object?>{}),
      );
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retour'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
    });

    testWidgets('« Facture d’origine » du pied ouvre la facture', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: _args,
        server: creditNotesApi(),
      );
      await tester.tap(find.text('Facture d’origine').last);
      await tester.pumpAndSettle();
      expect(find.text('Lignes'), findsOneWidget);
      expect(find.text('Facture'), findsOneWidget);
    });

    testWidgets('le PDF est demandé au serveur', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: _args,
        server: creditNotesApi(),
      );
      await openPdf(
        tester,
        opened.app,
        () => tester.tap(find.text('Télécharger le PDF')),
        '$base/invoices/$creditNoteId/pdf',
      );
    });
  });
}

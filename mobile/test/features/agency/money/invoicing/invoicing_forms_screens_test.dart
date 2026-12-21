import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/money/invoicing/invoicing_route_names.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import 'invoicing_fixtures.dart';
import 'invoicing_screens_harness.dart';

void main() {
  group('formulaire de brouillon', () {
    testWidgets('champs obligatoires signalés, aucune écriture', (
      tester,
    ) async {
      final opened = await openInvoicing(tester, InvoicingRoutes.invoiceForm);
      expect(find.text('Nouvelle facture'), findsWidgets);
      await tester.tap(find.text('Enregistrer le brouillon'));
      await tester.pumpAndSettle();
      expect(find.text('Choisissez le destinataire'), findsOneWidget);
      expect(find.text('Corrigez les champs signalés.'), findsOneWidget);
      expect(writesOf(opened.app), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ajout et suppression de ligne', (tester) async {
      await openInvoicing(tester, InvoicingRoutes.invoiceForm);
      expect(find.text('Ligne 1'), findsOneWidget);
      await scrollToFinder(tester, find.text('Ajouter une ligne'));
      await tester.tap(find.text('Ajouter une ligne'));
      await tester.pumpAndSettle();
      expect(find.text('Ligne 2'), findsOneWidget);
      await tester.tap(find.text('Supprimer').first);
      await tester.pumpAndSettle();
      expect(find.text('Ligne 2'), findsNothing);
      expect(find.text('Supprimer'), findsNothing);
    });

    testWidgets('saisie complète : corps exact, rien de calculé côté app', (
      tester,
    ) async {
      final server = InvoicingApi(
        onWrite: (call) => {'data': invoiceJson(status: 'draft')},
      );
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoiceForm,
        server: server,
      );
      await tester.tap(
        find.text('Choisir un locataire, propriétaire ou tiers'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camille Hernandez').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choisir la nature'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Honoraires de gestion').last);
      await tester.pumpAndSettle();
      await typeInto(tester, fieldDescription, 'Honoraires de décembre');
      await typeInto(tester, fieldQuantity, '1,5');
      await typeInto(tester, fieldPrice, '200,00');
      expect(find.textContaining('300,00'), findsWidgets);
      await tester.tap(find.text('Enregistrer le brouillon'));
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices');
      final body = post.body! as Map<String, Object?>;
      expect(body['recipient_party_id'], partyId);
      final line = (body['lines']! as List<Object?>).single! as Map;
      expect(line['item_term_id'], termId);
      expect(line['quantity_milli'], 1500);
      expect(line['unit_price'], 20000);
      expect(line['tax_category'], 'S');
      expect(line['tax_rate_key'], 'fr_vat_normal');
      expect(body.keys, isNot(contains('total_gross')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('refus du serveur : erreur affichée sous la ligne', (
      tester,
    ) async {
      final server = InvoicingApi(
        onWrite: (call) => problem(
          422,
          'invoice_tax_rate_not_allowed',
          'Taux non autorisé.',
          fieldErrors: {
            'lines.0.tax_rate_key': ['Taux non autorisé pour cette nature.'],
          },
        ),
      );
      await openInvoicing(tester, InvoicingRoutes.invoiceForm, server: server);
      await tester.tap(
        find.text('Choisir un locataire, propriétaire ou tiers'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camille Hernandez').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choisir la nature'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Honoraires de gestion').last);
      await tester.pumpAndSettle();
      await typeInto(tester, fieldDescription, 'Honoraires');
      await typeInto(tester, fieldPrice, '10');
      await tester.tap(find.text('Enregistrer le brouillon'));
      await tester.pumpAndSettle();
      expect(find.text('Taux non autorisé pour cette nature.'), findsOneWidget);
    });

    testWidgets('modification : valeurs du brouillon reprises', (tester) async {
      final server =
          InvoicingApi(
              onWrite: (call) => {'data': invoiceJson(status: 'draft')},
            )
            ..invoice = invoiceJson(
              id: draftId,
              status: 'draft',
              number: null,
              outstanding: null,
              payments: [],
            );
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoiceForm,
        arguments: const ResourceArgs(draftId),
        server: server,
      );
      expect(find.text('Modifier le brouillon'), findsWidgets);
      expect(find.text('Camille Hernandez'), findsWidgets);
      await scrollToFinder(tester, find.text('Enregistrer les modifications'));
      await tester.tap(find.text('Enregistrer les modifications'));
      await tester.pumpAndSettle();
      final patch = writesOf(opened.app).single;
      expect(patch.method, 'PATCH');
      expect(patch.path, '$base/invoices/$draftId');
      expect((patch.body! as Map)['lock_version'], 1);
    });
  });

  group('formulaire d’avoir', () {
    testWidgets('avoir total : motif obligatoire puis émission confirmée', (
      tester,
    ) async {
      final server = InvoicingApi(
        onWrite: (call) => {
          'data': invoiceJson(id: creditNoteId, kind: 'credit_note'),
        },
      );
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        arguments: const ResourceArgs(invoiceId),
        server: server,
      );
      expect(find.text('Reste dû (plafond de l’avoir)'), findsOneWidget);
      await tester.tap(find.text('Émettre l’avoir'));
      await tester.pumpAndSettle();
      expect(
        find.text('Le motif doit faire entre 2 et 255 caractères'),
        findsOneWidget,
      );
      expect(writesOf(opened.app), isEmpty);
      await typeInto(tester, fieldReason, 'Erreur de prix');
      await tester.tap(find.text('Émettre l’avoir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Émettre l’avoir').last);
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$invoiceId/credit-notes');
      final body = post.body! as Map<String, Object?>;
      expect(body['full'], isTrue);
      expect(body['reason'], 'Erreur de prix');
      expect(body.keys, isNot(contains('amount')));
    });

    testWidgets('avoir partiel : quantité par ligne, plafond contrôlé', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        arguments: const ResourceArgs(invoiceId),
        server: InvoicingApi(
          onWrite: (call) => {
            'data': invoiceJson(id: creditNoteId, kind: 'credit_note'),
          },
        ),
      );
      await tester.tap(find.text('Avoir partiel'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 restant'), findsOneWidget);
      await typeInto(tester, fieldReason, 'Erreur de prix');
      await typeInto(tester, fieldCreditQuantity, '2');
      await tester.tap(find.text('Émettre l’avoir'));
      await tester.pumpAndSettle();
      expect(find.text('Au plus 1 restant'), findsOneWidget);
      expect(writesOf(opened.app), isEmpty);
      await typeInto(tester, fieldCreditQuantity, '0,5');
      await tester.tap(find.text('Émettre l’avoir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Émettre l’avoir').last);
      await tester.pumpAndSettle();
      final body = writesOf(opened.app).single.body! as Map<String, Object?>;
      expect(body['full'], isFalse);
      expect(body['lines'], [
        {'line_id': lineId, 'quantity_milli': 500},
      ]);
    });

    testWidgets('avoir partiel sans quantité : refusé localement', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        arguments: const ResourceArgs(invoiceId),
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await tester.tap(find.text('Avoir partiel'));
      await tester.pumpAndSettle();
      await typeInto(tester, fieldReason, 'Erreur de prix');
      await tester.tap(find.text('Émettre l’avoir'));
      await tester.pumpAndSettle();
      expect(find.textContaining('au moins une ligne'), findsOneWidget);
      expect(writesOf(opened.app), isEmpty);
    });
  });
}

import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/widgets/app_button.dart';
import 'package:eguardimmo/features/agency/money/invoicing/invoicing_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import '../select_helper.dart';
import 'invoicing_fixtures.dart';
import 'invoicing_screens_harness.dart';

const _args = ResourceArgs(invoiceId);

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(Dialog), matching: find.text(text));

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<AppButton>(find.widgetWithText(AppButton, label)).onPressed !=
    null;

InvoicingApi _unpaid({Object? Function(RecordedCall call)? onWrite}) =>
    InvoicingApi(onWrite: onWrite)
      ..invoice = invoiceJson(payments: [], outstanding: 24000);

void main() {
  group('fiche facture : contenu', () {
    testWidgets('cartouche, lignes, totaux, règlements et pied à 320 px', (
      tester,
    ) async {
      await openInvoicing(tester, InvoicingRoutes.invoice, arguments: _args);
      expect(tester.takeException()?.toString(), isNull);
      expect(find.text('Facture'), findsOneWidget);
      expect(find.text('F-2026-0001'), findsOneWidget);
      expect(find.text('Camille Hernandez · particulier'), findsOneWidget);
      expect(find.text('Émise'), findsOneWidget);
      expect(find.text('Émise le'), findsOneWidget);
      expect(find.text('Échéance'), findsOneWidget);
      expect(find.text('Envoi au destinataire'), findsOneWidget);
      expect(find.text('Non envoyée'), findsOneWidget);
      expect(find.text('Lignes'), findsOneWidget);
      expect(find.text('Honoraires de gestion — décembre'), findsOneWidget);
      expect(
        find.text('1 × ${const Money(20000, 'EUR').text} HT · TVA 20 %'),
        findsOneWidget,
      );
      await scrollToFinder(tester, find.text('Règlements reçus'));
      expect(find.text('Totaux'), findsOneWidget);
      expect(find.textContaining('TVA 20 % sur'), findsOneWidget);
      expect(find.text('Total HT'), findsOneWidget);
      expect(find.text('Total TVA'), findsOneWidget);
      expect(find.text('Total TTC'), findsOneWidget);
      expect(find.text('Avoirs émis'), findsOneWidget);
      expect(find.text('−${const Money(10000, 'EUR').text}'), findsOneWidget);
      expect(find.text('Règlements · 1'), findsOneWidget);
      expect(find.text('VIR-1204'), findsOneWidget);
      expect(find.text('Virement'), findsOneWidget);
      expect(find.textContaining('Reçu le'), findsOneWidget);
      expect(find.byTooltip('Annuler le règlement'), findsOneWidget);
      expect(find.text('Enregistrer un règlement'), findsOneWidget);
      expect(find.text('Émettre un avoir'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('texte agrandi à 200 % sans débordement', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        textScale: 2,
      );
      await scrollToFinder(tester, find.text('Envoyer'));
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('facture marquée en retard par le serveur', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi()
          ..invoice = invoiceJson(
            overdueFlaggedAt: '2026-12-15T00:00:00+00:00',
          ),
      );
      expect(find.text('En retard'), findsOneWidget);
    });

    testWidgets('aucun règlement : message centré', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: _unpaid(),
      );
      await scrollToFinder(tester, find.text('Aucun règlement'));
      expect(find.text('Règlements · 0'), findsOneWidget);
      expect(
        find.text('Les règlements saisis apparaissent ici.'),
        findsOneWidget,
      );
      await scrollToFinder(tester, find.text('Annuler la facture'));
      expect(_enabled(tester, 'Annuler la facture'), isTrue);
    });

    testWidgets('un règlement annulé reste affiché, sans action', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi()
          ..invoice = invoiceJson(
            payments: [paymentJson(cancelledAt: '2026-12-11T10:00:00+00:00')],
          ),
      );
      await scrollToFinder(tester, find.text('Règlements · 0'));
      expect(find.text('Annulé'), findsOneWidget);
      expect(find.byTooltip('Annuler le règlement'), findsNothing);
    });

    testWidgets('facture payée : seulement le PDF dans le pied', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi()
          ..invoice = invoiceJson(status: 'paid', outstanding: 0),
      );
      expect(find.text('Enregistrer un règlement'), findsNothing);
      expect(find.text('Émettre un avoir'), findsNothing);
      expect(find.text('PDF'), findsOneWidget);
      await scrollToFinder(tester, find.text('Envoyer'));
      expect(find.text('Annuler la facture'), findsNothing);
    });

    testWidgets('lecture seule : ni règlement, ni envoi, ni annulation', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi()..roles = rolesJson(invoices: 'read'),
      );
      expect(find.text('Enregistrer un règlement'), findsNothing);
      expect(find.byTooltip('Annuler le règlement'), findsNothing);
      expect(find.text('Envoyer'), findsNothing);
      expect(find.text('Annuler la facture'), findsNothing);
      expect(find.text('PDF'), findsOneWidget);
    });

    testWidgets('introuvable : message et reprise', (tester) async {
      final api = InvoicingApi();
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(draftId),
        server: api,
      );
      expect(find.text('Réessayer'), findsOneWidget);
      expect(tester.takeException()?.toString(), isNull);
    });
  });

  group('fiche facture : règlement', () {
    Future<void> openPayment(WidgetTester tester) async {
      await tester.tap(find.text('Enregistrer un règlement'));
      await tester.pumpAndSettle();
    }

    testWidgets('montant manquant ou trop élevé : aucune écriture', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await openPayment(tester);
      expect(find.text('Reste dû : '), findsNothing);
      expect(find.textContaining('Reste dû :'), findsOneWidget);
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Saisissez un montant supérieur à 0 (ex. 140,00).'),
        findsOneWidget,
      );
      await tester.enterText(inputByHint('Ex. 850,00'), '999');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Le règlement dépasse le reste dû (${const Money(14000, 'EUR').text}).',
        ),
        findsOneWidget,
      );
      expect(writesOf(opened.app), isEmpty);
    });

    testWidgets('solder : montant entier, moyen, date, relecture, toast', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await openPayment(tester);
      await tester.tap(find.text('Solder · ${const Money(14000, 'EUR').text}'));
      await tester.pump();
      await choose(tester, 'Moyen de paiement *', 'Chèque');
      await tester.enterText(
        inputByHint('N° de virement, de chèque…'),
        'CHQ-12',
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$invoiceId/payments');
      final body = post.body! as Map<String, Object?>;
      expect(body['amount'], 14000);
      expect(body['method'], 'cheque');
      expect(body['paid_on'], '2026-12-21');
      expect(body['reference'], 'CHQ-12');
      expect(
        find.text(
          'Règlement de ${const Money(14000, 'EUR').text} enregistré · facture payée',
        ),
        findsOneWidget,
      );
      expect(
        opened.app.api.calls.where(
          (c) => c.path == '$base/invoices/$invoiceId',
        ),
        hasLength(2),
      );
    });

    testWidgets('50 % : règlement partiel, toast sans « facture payée »', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await openPayment(tester);
      await tester.tap(find.text('50 %'));
      await tester.pump();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect((writesOf(opened.app).single.body! as Map)['amount'], 7000);
      expect(
        find.text('Règlement de ${const Money(7000, 'EUR').text} enregistré'),
        findsOneWidget,
      );
    });

    testWidgets('refus du serveur : message dans la feuille', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi(
          onWrite: (call) => problem(
            422,
            'invoice_payment_invalid',
            'Règlement refusé : date dans le futur.',
          ),
        ),
      );
      await openPayment(tester);
      await tester.tap(find.text('50 %'));
      await tester.pump();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('date dans le futur'), findsOneWidget);
      expect(find.text('Enregistrer'), findsOneWidget);
    });

    testWidgets('annuler la feuille : aucune écriture', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await openPayment(tester);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Reste dû :'), findsNothing);
      expect(writesOf(opened.app), isEmpty);
    });
  });

  group('fiche facture : annulations et envoi', () {
    testWidgets('annulation d’un règlement : confirmation puis écriture', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await scrollToFinder(tester, find.byTooltip('Annuler le règlement'));
      await tester.tap(find.byTooltip('Annuler le règlement'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Annuler le règlement VIR-1204 de'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retour'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
      await tester.tap(find.byTooltip('Annuler le règlement'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(
        writesOf(opened.app).single.path,
        '$base/invoice-payments/$paymentId/cancel',
      );
      expect(find.text('Règlement annulé'), findsOneWidget);
    });

    testWidgets('annulation de la facture : motif obligatoire, avoir total', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: _unpaid(onWrite: (call) => creditNoteIssued()),
      );
      await scrollToFinder(tester, find.text('Annuler la facture'));
      await tester.tap(find.text('Annuler la facture'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Un avoir de ${const Money(24000, 'EUR').text}'),
        findsOneWidget,
      );
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Indiquez un motif de 2 caractères minimum.'),
        findsOneWidget,
      );
      expect(writesOf(opened.app), isEmpty);
      await tester.enterText(
        inputByHint('Ex. erreur de saisie, annulation du client…'),
        'Erreur de saisie',
      );
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$invoiceId/credit-notes');
      final body = post.body! as Map<String, Object?>;
      expect(body['full'], isTrue);
      expect(body['reason'], 'Erreur de saisie');
      expect(
        find.text('Avoir AV-2026-0004 émis · facture annulée'),
        findsOneWidget,
      );
    });

    testWidgets('règlement enregistré : annulation de facture bloquée', (
      tester,
    ) async {
      await openInvoicing(tester, InvoicingRoutes.invoice, arguments: _args);
      await scrollToFinder(tester, find.text('Annuler la facture'));
      expect(_enabled(tester, 'Annuler la facture'), isFalse);
      expect(
        find.textContaining('Un règlement est enregistré : annulez-le d’abord'),
        findsOneWidget,
      );
    });

    testWidgets('envoi : POST sans corps, toast, relecture', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await scrollToFinder(tester, find.text('Envoyer'));
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer').last);
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$invoiceId/send');
      expect(post.body, isNull);
      expect(find.text('Facture envoyée à Camille Hernandez'), findsOneWidget);
    });

    testWidgets('envoi limité : délai affiché dans la fiche', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: InvoicingApi(
          onWrite: (call) => const ApiException(
            statusCode: 429,
            message: 'Trop de requêtes.',
            code: 'too_many_requests',
            retryAfterSeconds: 30,
          ),
        ),
      );
      await scrollToFinder(tester, find.text('Envoyer'));
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer').last);
      await tester.pumpAndSettle();
      await scrollToFinder(tester, find.textContaining('Réessayez dans 30 s'));
      expect(find.textContaining('Réessayez dans 30 s'), findsOneWidget);
      expect(tester.takeException()?.toString(), isNull);
    });
  });

  group('fiche facture : navigation et PDF', () {
    testWidgets('le PDF est demandé au serveur', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
      );
      await openPdf(
        tester,
        opened.app,
        () => tester.tap(find.text('PDF')),
        '$base/invoices/$invoiceId/pdf',
      );
    });

    testWidgets('« Émettre un avoir » ouvre le formulaire présélectionné', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: _unpaid(),
      );
      await tester.tap(find.text('Émettre un avoir'));
      await tester.pumpAndSettle();
      expect(find.text('Nouvel avoir'), findsOneWidget);
      expect(find.text('Type d’avoir'), findsOneWidget);
    });

    testWidgets('brouillon : « Modifier » ouvre le formulaire', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(draftId),
        server: InvoicingApi()
          ..invoice = invoiceJson(
            id: draftId,
            status: 'draft',
            number: null,
            outstanding: null,
            payments: [],
          ),
      );
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier le brouillon'), findsWidgets);
    });
  });

  group('fiche facture : avoirs liés et brouillon', () {
    testWidgets('avoirs liés : carte, type, ouverture de la fiche avoir', (
      tester,
    ) async {
      final note = invoiceJson(
        id: creditNoteId,
        kind: 'credit_note',
        number: 'AV-2026-0001',
        creditedInvoiceId: invoiceId,
        creditReason: 'Remise commerciale',
        lines: [lineJson(quantity: 400, net: 8000, credited: lineId)],
        payments: [],
      );
      final server = InvoicingApi()
        ..creditNotes = [
          {
            ...rowJson(id: creditNoteId, kind: 'credit_note'),
            'credited_invoice_id': invoiceId,
          },
        ]
        ..others = {creditNoteId: note};
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: _args,
        server: server,
      );
      await scrollToFinder(tester, find.text('Avoirs liés · 1'));
      expect(find.text('AV-2026-0001'), findsOneWidget);
      expect(find.text('Avoir total'), findsOneWidget);
      expect(find.textContaining('Remise commerciale'), findsOneWidget);
      await tester.tap(find.text('AV-2026-0001'));
      await tester.pumpAndSettle();
      expect(find.text('Lignes créditées'), findsOneWidget);
    });

    testWidgets('brouillon : modifier, abandonner, émettre', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(draftId),
        server: InvoicingApi(onWrite: (call) => issued(draftId))
          ..invoice = invoiceJson(
            id: draftId,
            status: 'draft',
            number: null,
            outstanding: null,
            payments: [],
          ),
      );
      expect(find.text('Brouillon'), findsWidgets);
      expect(find.text('Modifier'), findsOneWidget);
      expect(find.text('Abandonner'), findsOneWidget);
      expect(find.text('PDF'), findsNothing);
      expect(find.textContaining('Règlements'), findsNothing);
      expect(find.text('À l’émission'), findsWidgets);
      await tester.tap(find.text('Émettre la facture'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
      await tester.tap(_inDialog('Émettre'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app).single.path, '$base/invoices/$draftId/issue');
      expect(find.text('Facture émise'), findsOneWidget);
    });

    testWidgets('brouillon : abandon, retour à la liste', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(draftId),
        server: InvoicingApi(onWrite: (call) => <String, Object?>{})
          ..invoice = invoiceJson(
            id: draftId,
            status: 'draft',
            number: null,
            outstanding: null,
            payments: [],
          ),
      );
      await tester.tap(find.text('Abandonner'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(
        writesOf(opened.app).single.path,
        '$base/invoices/$draftId/discard',
      );
      expect(find.text('Lignes'), findsNothing);
    });
  });
}

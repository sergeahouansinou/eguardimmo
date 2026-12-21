import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/agency/money/invoicing/invoicing_route_names.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'invoicing_fixtures.dart';
import 'invoicing_screens_harness.dart';

void main() {
  group('liste des factures', () {
    testWidgets('indicateurs, onglets et ligne à 320 px', (tester) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      expect(tester.takeException(), isNull);
      expect(find.text('F-2026-0001'), findsWidgets);
      expect(find.textContaining('Camille Hernandez'), findsWidgets);
      expect(find.text('Facturé ce mois'), findsOneWidget);
      expect(find.textContaining('En retard'), findsWidgets);
      expect(find.text('Nouveau brouillon de facture'), findsOneWidget);
      final call = opened.app.api.calls.firstWhere(
        (c) => c.path == '$base/invoices/overview',
      );
      expect(call.query!['tab'], 'all');
    });

    testWidgets('texte agrandi sans débordement', (tester) async {
      await openInvoicing(tester, MoneyRoutes.invoices, textScale: 1.6);
      expect(tester.takeException(), isNull);
    });

    testWidgets('onglet « En retard » : filtre envoyé au serveur', (
      tester,
    ) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      await tester.ensureVisible(find.text('En retard 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('En retard 1'));
      await tester.pumpAndSettle();
      final tabs = [
        for (final call in opened.app.api.calls)
          if (call.path == '$base/invoices/overview') call.query!['tab'],
      ];
      expect(tabs.last, 'overdue');
    });

    testWidgets('période « Ce mois » : bornes envoyées au serveur', (
      tester,
    ) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      await tester.tap(find.text('Ce mois'));
      await tester.pumpAndSettle();
      final last = opened.app.api.calls.lastWhere(
        (c) => c.path == '$base/invoices/overview',
      );
      expect(last.query!['from'], '2026-12-01');
      expect(last.query!['to'], '2026-12-31');
    });

    testWidgets('liste vide : message, pas de tableau', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi()..rows = [],
      );
      expect(find.textContaining('Aucune facture'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('accès en lecture seule : pas de création', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi()..roles = rolesJson(invoices: 'read'),
      );
      expect(find.text('Nouveau brouillon de facture'), findsNothing);
      expect(find.text('F-2026-0001'), findsWidgets);
    });

    testWidgets('403 agence seulement : message dans l’écran', (tester) async {
      final api = InvoicingApi();
      final app = await pumpApp(
        tester,
        handler: (call) {
          if (call.path == '$base/invoices/overview') {
            return problem(
              403,
              'invoicing_agency_only',
              'Fonction réservée aux agences.',
            );
          }
          return api.call(call) ?? agencyApi(call);
        },
        size: const Size(320, 900),
        profiles: [Fixtures.organizationProfile(kind: 'agency')],
      );
      await tester.tap(profileButton('Voyageur'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agence Rhône Immo'));
      await tester.pumpAndSettle();
      app.router.navigator!.pushNamed<Object?>(MoneyRoutes.invoices);
      await tester.pumpAndSettle();
      expect(find.textContaining('agence'), findsWidgets);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ouverture de la fiche depuis la ligne', (tester) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      await tester.tap(find.text('F-2026-0001').first);
      await tester.pumpAndSettle();
      expect(find.text('Lignes'), findsOneWidget);
      expect(
        opened.app.api.calls.map((c) => c.path),
        contains('$base/invoices/$invoiceId'),
      );
    });
  });

  group('liste des avoirs', () {
    testWidgets('avoirs émis et total crédité', (tester) async {
      final server = InvoicingApi()
        ..rows = [
          rowJson(
            id: creditNoteId,
            kind: 'credit_note',
            number: 'AV-2026-0001',
            state: 'credit_note',
            outstanding: null,
          ),
        ];
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.creditNotes,
        server: server,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('AV-2026-0001'), findsWidgets);
      expect(find.text('Total crédité TTC'), findsOneWidget);
      expect(find.text('Nouvel avoir'), findsWidgets);
      final call = opened.app.api.calls.firstWhere(
        (c) => c.path == '$base/invoices/overview',
      );
      expect(call.query!['state'], 'credit_note');
      expect(call.query!.containsKey('tab'), isFalse);
    });
  });

  group('fiche', () {
    testWidgets('lignes, TVA, règlements et actions à 320 px', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(invoiceId),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('F-2026-0001'), findsWidgets);
      expect(find.text('Honoraires de gestion — décembre'), findsOneWidget);
      expect(find.text('Aperçu du PDF'), findsOneWidget);
      expect(find.text('Émettre un avoir'), findsOneWidget);
      expect(find.text('Enregistrer un règlement'), findsOneWidget);
      await scrollToFinder(tester, find.text('Chronologie'));
      expect(find.textContaining('Règlement reçu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('texte agrandi sans débordement', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(invoiceId),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('règlement : montant en entier, relecture ensuite', (
      tester,
    ) async {
      final server = InvoicingApi(onWrite: (call) => <String, Object?>{});
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(invoiceId),
        server: server,
      );
      await tester.tap(find.text('Enregistrer un règlement'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solder'));
      await tester.pump();
      await tester.tap(find.text('Enregistrer le règlement'));
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$invoiceId/payments');
      final body = post.body! as Map<String, Object?>;
      expect(body['amount'], 14000);
      expect(body['method'], 'transfer');
      expect(body['paid_on'], '2026-12-21');
      expect(tester.takeException(), isNull);
    });

    testWidgets('règlement : montant manquant, aucune écriture', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(invoiceId),
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await tester.tap(find.text('Enregistrer un règlement'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer le règlement'));
      await tester.pumpAndSettle();
      expect(find.text('Montant obligatoire'), findsOneWidget);
      expect(writesOf(opened.app), isEmpty);
    });

    testWidgets('règlement refusé par le serveur : message dans la feuille', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(invoiceId),
        server: InvoicingApi(
          onWrite: (call) => problem(
            422,
            'invoice_payment_invalid',
            'Règlement refusé : date dans le futur.',
          ),
        ),
      );
      await tester.tap(find.text('Enregistrer un règlement'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solder'));
      await tester.pump();
      await tester.tap(find.text('Enregistrer le règlement'));
      await tester.pumpAndSettle();
      expect(find.textContaining('date dans le futur'), findsOneWidget);
      expect(find.text('Enregistrer le règlement'), findsOneWidget);
    });

    testWidgets('annulation d’un règlement : confirmation puis écriture', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(invoiceId),
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      final cancel = find.text('Annuler ce règlement');
      await scrollToFinder(tester, cancel);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler le règlement'));
      await tester.pumpAndSettle();
      expect(
        writesOf(opened.app).single.path,
        '$base/invoice-payments/$paymentId/cancel',
      );
    });

    testWidgets('brouillon : émission après confirmation', (tester) async {
      final server = InvoicingApi(onWrite: (call) => <String, Object?>{})
        ..invoice = invoiceJson(
          id: draftId,
          status: 'draft',
          number: null,
          outstanding: null,
          payments: [],
        );
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(draftId),
        server: server,
      );
      expect(find.text('Modifier'), findsOneWidget);
      expect(find.text('Abandonner le brouillon'), findsOneWidget);
      expect(find.text('Aperçu du PDF'), findsNothing);
      await tester.tap(find.text('Émettre la facture'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
      await tester.tap(find.text('Émettre la facture').last);
      await tester.pumpAndSettle();
      expect(writesOf(opened.app).single.path, '$base/invoices/$draftId/issue');
    });

    testWidgets('envoi : destinataire et e-mail affichés, envoi sans corps', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(invoiceId),
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      expect(find.textContaining('camille@example.test'), findsOneWidget);
      await tester.tap(find.text('Envoyer').last);
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$invoiceId/send');
      expect(post.body, isNull);
    });

    testWidgets('envoi : adresse absente, bouton désactivé', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(invoiceId),
        server: InvoicingApi(onWrite: (call) => <String, Object?>{})
          ..party = partyShowJson(withEmail: false),
      );
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      expect(find.textContaining('pas d’adresse'), findsOneWidget);
      await tester.tap(find.text('Envoyer').last, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
    });

    testWidgets('envoi limité : délai affiché dans la feuille', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.invoice,
        arguments: const ResourceArgs(invoiceId),
        server: InvoicingApi(
          onWrite: (call) => const ApiException(
            statusCode: 429,
            message: 'Trop de requêtes.',
            code: 'too_many_requests',
            retryAfterSeconds: 30,
          ),
        ),
      );
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('30'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('avoir : facture d’origine et motif', (tester) async {
      final server = InvoicingApi()
        ..invoice = invoiceJson(
          id: creditNoteId,
          kind: 'credit_note',
          number: 'AV-2026-0001',
          creditedInvoiceId: invoiceId,
          creditReason: 'Erreur de prix',
          lines: [lineJson(credited: lineId)],
          payments: [],
        );
      server.others[invoiceId] = invoiceJson();
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNote,
        arguments: const ResourceArgs(creditNoteId),
        server: server,
      );
      expect(find.text('Erreur de prix'), findsWidgets);
      expect(find.text('Enregistrer un règlement'), findsNothing);
      expect(find.text('Émettre un avoir'), findsNothing);
      expect(tester.takeException(), isNull);
      expect(opened.app.api.calls, isNotEmpty);
    });
  });
}

import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/money/invoicing/invoicing_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import '../select_helper.dart';
import 'invoicing_fixtures.dart';
import 'invoicing_screens_harness.dart';

InvoicingApi _unpaid({Object? Function(RecordedCall call)? onWrite}) =>
    InvoicingApi(onWrite: onWrite)
      ..invoice = invoiceJson(payments: [], outstanding: 24000);

Future<void> _pickInvoice(WidgetTester tester) =>
    choose(tester, 'Facture à créditer *', 'F-2026-0001');

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.text('Émettre l’avoir'));
  await tester.pumpAndSettle();
}

Future<void> _typeReason(WidgetTester tester, String text) async {
  await scrollToFinder(tester, find.byType(TextField));
  await tester.enterText(inputByHint(creditReason), text);
  await tester.pump();
}

Object? _noteAndSend(RecordedCall call) =>
    call.path.endsWith('/send') ? <String, Object?>{} : creditNoteIssued();

void main() {
  group('nouvel avoir : contenu', () {
    testWidgets('choix de la facture, aucune section tant qu’aucun choix', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: _unpaid(),
      );
      expect(tester.takeException()?.toString(), isNull);
      expect(find.text('Nouvel avoir'), findsOneWidget);
      expect(find.text('Facture à créditer *'), findsOneWidget);
      await openSelector(tester, 'Facture à créditer *');
      expect(find.text('F-2026-0001'), findsOneWidget);
      expect(find.textContaining('Camille Hernandez ·'), findsOneWidget);
      expect(
        find.textContaining(const Money(24000, 'EUR').text),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Type d’avoir'), findsNothing);
      expect(find.text('Émettre l’avoir'), findsOneWidget);
    });

    testWidgets('sélection : type, totaux, motif et envoi à 320 px', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: _unpaid(),
      );
      await _pickInvoice(tester);
      expect(find.text('Type d’avoir'), findsOneWidget);
      expect(find.text('Total (solde dû)'), findsOneWidget);
      expect(find.text('Partiel (par ligne)'), findsOneWidget);
      expect(find.textContaining('Avoir du solde dû'), findsOneWidget);
      expect(find.text('Total HT'), findsNothing);
      expect(find.text('Total TTC crédité'), findsOneWidget);
      expect(find.text('Reste dû après l’avoir'), findsOneWidget);
      await scrollToFinder(tester, find.text('Envoyer au destinataire'));
      expect(find.text('Motif de l’avoir *'), findsOneWidget);
      expect(find.text('0 / 255'), findsOneWidget);
      expect(find.text('E-mail avec le PDF de l’avoir.'), findsOneWidget);
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('texte à 200 % sans débordement', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: _unpaid(),
        textScale: 2,
      );
      await _pickInvoice(tester);
      await tester.tap(find.text('Partiel (par ligne)'));
      await tester.pumpAndSettle();
      await scrollToFinder(tester, find.text('Envoyer au destinataire'));
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('aucune facture créditable : message centré', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: InvoicingApi()..rows = [],
      );
      expect(find.text('Aucune facture à créditer'), findsOneWidget);
    });

    testWidgets('liste en erreur : message et reprise', (tester) async {
      final server = _unpaid();
      server.before = (call) => call.path == '$base/invoices/overview'
          ? problem(500, 'server_error', 'Service indisponible.')
          : null;
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: server,
      );
      expect(find.text('Réessayer'), findsOneWidget);
      server.before = null;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      await openSelector(tester, 'Facture à créditer *');
      expect(find.text('F-2026-0001'), findsOneWidget);
    });

    testWidgets('facture illisible : message et reprise dans la section', (
      tester,
    ) async {
      final server = _unpaid();
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: server,
      );
      server.before = (call) => call.path == '$base/invoices/$invoiceId'
          ? problem(404, 'not_found', 'Facture introuvable.')
          : null;
      await _pickInvoice(tester);
      expect(find.text('Facture introuvable.'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Type d’avoir'), findsNothing);
    });

    testWidgets('facture présélectionnée par les arguments', (tester) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        arguments: const ResourceArgs(invoiceId),
        server: _unpaid(),
      );
      expect(find.text('Type d’avoir'), findsOneWidget);
    });
  });

  group('nouvel avoir : validations', () {
    testWidgets('sans facture : message, aucune écriture', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: _unpaid(onWrite: _noteAndSend),
      );
      await _submit(tester);
      expect(find.text('Choisissez la facture à créditer.'), findsOneWidget);
      expect(writesOf(opened.app), isEmpty);
    });

    testWidgets('partiel sans unité : au moins une unité à créditer', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: _unpaid(onWrite: _noteAndSend),
      );
      await _pickInvoice(tester);
      await tester.tap(find.text('Partiel (par ligne)'));
      await tester.pumpAndSettle();
      await _submit(tester);
      await scrollToFinder(
        tester,
        find.text('Sélectionnez au moins une unité à créditer.'),
      );
      expect(
        find.text('Sélectionnez au moins une unité à créditer.'),
        findsOneWidget,
      );
      expect(writesOf(opened.app), isEmpty);
    });

    testWidgets('motif trop court : message, aucune écriture', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: _unpaid(onWrite: _noteAndSend),
      );
      await _pickInvoice(tester);
      await _typeReason(tester, 'x');
      await _submit(tester);
      expect(
        find.text('Le motif doit comporter entre 2 et 255 caractères.'),
        findsOneWidget,
      );
      expect(writesOf(opened.app), isEmpty);
    });

    testWidgets('total supérieur au reste dû : avoir bloqué', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: InvoicingApi(onWrite: _noteAndSend),
      );
      await _pickInvoice(tester);
      expect(
        find.textContaining('dépasse le reste dû de la facture'),
        findsOneWidget,
      );
      await _typeReason(tester, 'Erreur de prix');
      await _submit(tester);
      await scrollToFinder(
        tester,
        find.text(
          'Réduisez le montant : un avoir ne peut pas dépasser le reste dû.',
        ),
      );
      expect(
        find.text(
          'Réduisez le montant : un avoir ne peut pas dépasser le reste dû.',
        ),
        findsOneWidget,
      );
      expect(writesOf(opened.app), isEmpty);
    });
  });

  group('nouvel avoir : émission', () {
    testWidgets('total avec envoi : deux écritures puis retour et toast', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: _unpaid(onWrite: _noteAndSend),
      );
      await _pickInvoice(tester);
      await _typeReason(tester, 'Erreur de prix');
      await _submit(tester);
      final posts = writesOf(opened.app);
      expect(posts.map((c) => c.path), [
        '$base/invoices/$invoiceId/credit-notes',
        '$base/invoices/$creditNoteId/send',
      ]);
      final body = posts.first.body! as Map<String, Object?>;
      expect(body['full'], isTrue);
      expect(body['reason'], 'Erreur de prix');
      expect(body.containsKey('lines'), isFalse);
      expect(find.text('Nouvel avoir'), findsNothing);
      expect(find.textContaining('Avoir AV-2026-0004 de'), findsOneWidget);
      expect(find.textContaining('envoyé à Camille Hernandez'), findsOneWidget);
    });

    testWidgets('partiel sans envoi : lignes en millièmes', (tester) async {
      final opened = await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: _unpaid(onWrite: _noteAndSend),
      );
      await _pickInvoice(tester);
      await tester.tap(find.text('Partiel (par ligne)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 restant'), findsOneWidget);
      await tester.tap(find.byTooltip('Ajouter une unité'));
      await tester.pumpAndSettle();
      expect(find.text('Total HT'), findsOneWidget);
      expect(find.text('Total TVA'), findsOneWidget);
      expect(find.text(const Money(24000, 'EUR').text), findsWidgets);
      await scrollToFinder(tester, find.text('Envoyer au destinataire'));
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await _typeReason(tester, 'Remise');
      await _submit(tester);
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$invoiceId/credit-notes');
      final body = post.body! as Map<String, Object?>;
      expect(body['full'], isFalse);
      expect(body['lines'], [
        {'line_id': lineId, 'quantity_milli': 1000},
      ]);
      expect(find.textContaining('envoyé à'), findsNothing);
    });

    testWidgets('facture soldée par l’avoir : annonce l’annulation', (
      tester,
    ) async {
      late InvoicingApi server;
      server = _unpaid(
        onWrite: (call) {
          if (call.path.endsWith('/credit-notes')) {
            server.invoice = invoiceJson(
              status: 'cancelled',
              payments: [],
              outstanding: 0,
            );
          }
          return _noteAndSend(call);
        },
      );
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: server,
      );
      await _pickInvoice(tester);
      await _typeReason(tester, 'Annulation');
      await _submit(tester);
      expect(
        find.textContaining('facture F-2026-0001 annulée'),
        findsOneWidget,
      );
    });

    testWidgets('refus du serveur : message, formulaire conservé', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        InvoicingRoutes.creditNoteForm,
        server: _unpaid(
          onWrite: (call) => problem(
            422,
            'invoice_credit_exceeds_outstanding',
            'L’avoir dépasse le reste dû.',
          ),
        ),
      );
      await _pickInvoice(tester);
      await _typeReason(tester, 'Erreur');
      await _submit(tester);
      await scrollToFinder(tester, find.text('L’avoir dépasse le reste dû.'));
      expect(find.text('L’avoir dépasse le reste dû.'), findsOneWidget);
      expect(find.text('Émettre l’avoir'), findsOneWidget);
    });
  });
}

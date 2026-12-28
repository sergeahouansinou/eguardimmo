import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/core/widgets/app_choice_chip.dart';
import 'package:eguardimmo/features/agency/money/invoicing/invoicing_route_names.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_query.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'invoicing_fixtures.dart';
import 'invoicing_screens_harness.dart';

List<Object?> _tabs(Harness app) => [
  for (final call in app.api.calls)
    if (call.path == '$base/invoices/overview') call.query!['tab'],
];

void main() {
  group('factures : contenu', () {
    testWidgets('indicateurs, carte, pastilles et totaux à 320 px', (
      tester,
    ) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      expect(tester.takeException()?.toString(), isNull);
      expect(find.text('Factures'), findsOneWidget);
      expect(find.text('Facturé ce mois'), findsOneWidget);
      expect(find.text(const Money(24000, 'EUR').text), findsWidgets);
      expect(find.text('Reste dû'), findsWidgets);
      expect(find.text('F-2026-0001'), findsOneWidget);
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('Émise'), findsOneWidget);
      expect(find.text('Honoraires de gestion — décembre'), findsOneWidget);
      expect(find.textContaining('échéance'), findsOneWidget);
      expect(find.textContaining('Total HT · TVA'), findsOneWidget);
      expect(find.text('Total TTC'), findsOneWidget);
      expect(find.byTooltip('Voir la facture'), findsOneWidget);
      expect(find.byTooltip('Nouvelle facture'), findsOneWidget);
      expect(_tabs(opened.app), ['all']);
    });

    testWidgets('texte agrandi à 200 % sans débordement', (tester) async {
      await openInvoicing(tester, MoneyRoutes.invoices, textScale: 2);
      expect(tester.takeException()?.toString(), isNull);
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        textScale: 2,
        size: const Size(375, 800),
      );
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('facture en retard : pastille « En retard » en plus', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi()..rows = [rowJson(state: 'overdue')],
      );
      expect(find.text('En retard'), findsNWidgets(2));
      expect(find.text('Émise'), findsOneWidget);
    });

    testWidgets('brouillon : échéance à fixer, pas de reste dû', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi()
          ..rows = [
            rowJson(
              id: draftId,
              number: null,
              status: 'draft',
              state: 'draft',
              outstanding: null,
            ),
          ],
      );
      expect(find.text('Brouillon'), findsNWidgets(2));
      expect(find.text('à fixer à l’émission'), findsOneWidget);
      expect(find.text('Reste dû'), findsOneWidget);
    });

    testWidgets('liste vide : message centré', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi()..rows = [],
      );
      expect(find.text('Aucune facture trouvée'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou le statut.'),
        findsOneWidget,
      );
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('lecture seule : pas de création', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi()..roles = rolesJson(invoices: 'read'),
      );
      expect(find.byTooltip('Nouvelle facture'), findsNothing);
      expect(find.text('F-2026-0001'), findsOneWidget);
    });

    testWidgets('403 agence seulement : message et reprise', (tester) async {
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
      expect(tester.takeException()?.toString(), isNull);
    });
  });

  group('factures : statut et recherche', () {
    testWidgets('statut En retard : onglet envoyé au serveur', (tester) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      await tester.tap(find.byType(PopupMenuButton<InvoiceScope>));
      await tester.pumpAndSettle();
      for (final label in [
        'Tous',
        'Brouillon',
        'Émise',
        'Partielle',
        'Payée',
        'En retard',
        'Annulée',
      ]) {
        expect(
          find.widgetWithText(PopupMenuItem<InvoiceScope>, label),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.widgetWithText(PopupMenuItem<InvoiceScope>, 'En retard'),
      );
      await tester.pumpAndSettle();
      expect(_tabs(opened.app).last, 'overdue');
    });

    testWidgets('statut Partielle : tri sur le statut de chaque ligne', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi()
          ..rows = [
            rowJson(),
            rowJson(
              id: draftId,
              number: 'F-2026-0002',
              status: 'partially_paid',
              outstanding: 9000,
            ),
          ],
      );
      expect(find.text('F-2026-0001'), findsOneWidget);
      await tester.tap(find.byType(PopupMenuButton<InvoiceScope>));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(PopupMenuItem<InvoiceScope>, 'Partielle'),
      );
      await tester.pumpAndSettle();
      expect(find.text('F-2026-0001'), findsNothing);
      expect(find.text('F-2026-0002'), findsOneWidget);
      expect(find.text('Partielle'), findsWidgets);
    });

    testWidgets('recherche : texte envoyé au serveur après le délai', (
      tester,
    ) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      await tester.enterText(inputByHint(searchInvoices), 'F-2026');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      final last = opened.app.api.calls.lastWhere(
        (c) => c.path == '$base/invoices/overview',
      );
      expect(last.query!['q'], 'F-2026');
    });
  });

  group('factures : navigation', () {
    testWidgets('la carte ouvre la fiche', (tester) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      await tester.tap(find.text('F-2026-0001'));
      await tester.pumpAndSettle();
      expect(find.text('Lignes'), findsOneWidget);
      expect(
        opened.app.api.calls.map((c) => c.path),
        contains('$base/invoices/$invoiceId'),
      );
    });

    testWidgets('« Émettre un avoir » ouvre le formulaire présélectionné', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi()
          ..invoice = invoiceJson(payments: [], outstanding: 24000),
      );
      await openRowMenu(tester, 'F-2026-0001');
      await tester.tap(find.text('Émettre un avoir'));
      await tester.pumpAndSettle();
      expect(find.text('Nouvel avoir'), findsOneWidget);
      expect(find.text('Type d’avoir'), findsOneWidget);
      expect(
        opened.app.api.calls.map((c) => c.path),
        contains('$base/invoices/$invoiceId'),
      );
      expect(InvoicingRoutes.creditNoteForm, contains('nouveau'));
    });
  });

  group('factures : actions de la ligne', () {
    testWidgets('menu d’une facture émise', (tester) async {
      await openInvoicing(tester, MoneyRoutes.invoices);
      await openRowMenu(tester, 'F-2026-0001');
      for (final label in [
        'Voir la facture',
        'Enregistrer un règlement',
        'Émettre un avoir',
        'Télécharger le PDF',
        'Envoyer par e-mail',
        'Annuler la facture (avoir total)',
        'Fermer',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Émettre la facture'), findsNothing);
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('Fermer'), findsNothing);
    });

    testWidgets('PDF : demandé au serveur depuis le menu', (tester) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      await openRowMenu(tester, 'F-2026-0001');
      await openPdf(
        tester,
        opened.app,
        () => tester.tap(find.text('Télécharger le PDF')),
        '$base/invoices/$invoiceId/pdf',
      );
    });

    testWidgets('« Enregistrer un règlement » ouvre la feuille de règlement', (
      tester,
    ) async {
      await openInvoicing(tester, MoneyRoutes.invoices);
      await openRowMenu(tester, 'F-2026-0001');
      await tester.tap(find.text('Enregistrer un règlement'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Reste dû : ', findRichText: true),
        findsWidgets,
      );
      expect(find.byType(TextField), findsWidgets);
      expect(find.text('Moyen de paiement *'), findsOneWidget);
    });

    testWidgets('envoi confirmé : POST sans corps puis toast', (tester) async {
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi(onWrite: (call) => <String, Object?>{}),
      );
      await openRowMenu(tester, 'F-2026-0001');
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
      await tester.tap(find.text('Retour'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
      await openRowMenu(tester, 'F-2026-0001');
      await tester.tap(find.text('Envoyer par e-mail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer'));
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$invoiceId/send');
      expect(post.body, isNull);
      expect(find.text('Facture envoyée à Camille Hernandez'), findsOneWidget);
    });

    testWidgets('annulation : motif obligatoire puis avoir total', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi(onWrite: (call) => creditNoteIssued()),
      );
      await openRowMenu(tester, 'F-2026-0001');
      await tester.tap(find.text('Annuler la facture (avoir total)'));
      await tester.pumpAndSettle();
      expect(find.text('Annuler la facture'), findsOneWidget);
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Indiquez un motif de 2 caractères minimum.'),
        findsOneWidget,
      );
      expect(writesOf(opened.app), isEmpty);
      await tester.enterText(inputByHint(dialogReason), 'Émise par erreur');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices/$invoiceId/credit-notes');
      final body = post.body! as Map<String, Object?>;
      expect(body['full'], isTrue);
      expect(body['reason'], 'Émise par erreur');
      expect(
        find.text('Avoir AV-2026-0004 émis · facture annulée'),
        findsOneWidget,
      );
    });

    testWidgets('annulation refusée par le serveur : message affiché', (
      tester,
    ) async {
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi(
          onWrite: (call) => problem(
            422,
            'invoice_credit_exceeds_outstanding',
            'L’avoir dépasse le reste dû.',
          ),
        ),
      );
      await openRowMenu(tester, 'F-2026-0001');
      await tester.tap(find.text('Annuler la facture (avoir total)'));
      await tester.pumpAndSettle();
      await tester.enterText(inputByHint(dialogReason), 'Erreur');
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('dépasse le reste dû'), findsOneWidget);
    });

    testWidgets('brouillon : émission confirmée avec échéance annoncée', (
      tester,
    ) async {
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi(onWrite: (call) => issued(draftId))
          ..rows = [
            rowJson(
              id: draftId,
              number: null,
              status: 'draft',
              state: 'draft',
              outstanding: null,
            ),
          ],
      );
      await openRowMenu(tester, 'Brouillon');
      expect(find.text('Télécharger le PDF'), findsNothing);
      await tester.tap(find.text('Émettre la facture'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
      await tester.tap(find.text('Émettre'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app).single.path, '$base/invoices/$draftId/issue');
      expect(
        find.textContaining('Facture F-2026-0007 émise · échéance'),
        findsOneWidget,
      );
    });

    testWidgets('brouillon : abandon après confirmation', (tester) async {
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi(onWrite: (call) => <String, Object?>{})
          ..rows = [
            rowJson(
              id: draftId,
              number: null,
              status: 'draft',
              state: 'draft',
              outstanding: null,
            ),
          ],
      );
      await openRowMenu(tester, 'Brouillon');
      await tester.tap(find.text('Abandonner le brouillon'));
      await tester.pumpAndSettle();
      expect(find.textContaining('sans numéro consommé'), findsOneWidget);
      await tester.tap(find.text('Retour'));
      await tester.pumpAndSettle();
      expect(writesOf(opened.app), isEmpty);
      await openRowMenu(tester, 'Brouillon');
      await tester.tap(find.text('Abandonner le brouillon'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();
      expect(
        writesOf(opened.app).single.path,
        '$base/invoices/$draftId/discard',
      );
      expect(find.text('Brouillon abandonné'), findsOneWidget);
    });
  });

  group('factures : nouveau brouillon', () {
    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Nouvelle facture'));
      await tester.pumpAndSettle();
    }

    Future<void> pickRecipient(WidgetTester tester) async {
      await tapText(tester, 'Choisir le destinataire');
      await tester.tap(find.text('Camille Hernandez').last);
      await tester.pumpAndSettle();
    }

    testWidgets('destinataire : un sélecteur avec recherche, sans puces', (
      tester,
    ) async {
      await openInvoicing(tester, MoneyRoutes.invoices);
      await openSheet(tester);
      expect(find.byType(AppChoiceChip), findsNothing);
      await tapText(tester, 'Choisir le destinataire');
      expect(find.text('Destinataire de la facture'), findsOneWidget);
    });

    for (final (label, server, message) in [
      (
        'natures de ligne',
        InvoicingApi()..itemTerms = {'data': <Object?>[]},
        'Aucune nature de ligne n’est disponible',
      ),
      (
        'taux de TVA',
        InvoicingApi()..taxRates = {'data': <Object?>[]},
        'Aucun taux de TVA n’est disponible',
      ),
    ]) {
      testWidgets('catalogue sans $label : état vide explicite', (
        tester,
      ) async {
        await openInvoicing(tester, MoneyRoutes.invoices, server: server);
        await openSheet(tester);
        expect(tester.takeException(), isNull);
        expect(find.textContaining(message), findsOneWidget);
        expect(find.text('Créer le brouillon'), findsNothing);
      });
    }

    testWidgets('champs obligatoires signalés, aucune écriture', (
      tester,
    ) async {
      final opened = await openInvoicing(tester, MoneyRoutes.invoices);
      await openSheet(tester);
      expect(find.text('Nouveau brouillon de facture'), findsOneWidget);
      await tapText(tester, 'Créer le brouillon');
      expect(find.text('Choisissez le destinataire.'), findsOneWidget);
      await pickRecipient(tester);
      await tapText(tester, 'Créer le brouillon');
      expect(find.text('La désignation est obligatoire.'), findsOneWidget);
      await tester.enterText(inputByHint(sheetDescription), 'Honoraires');
      await tapText(tester, 'Créer le brouillon');
      expect(
        find.text('Quantité et prix unitaire HT doivent être supérieurs à 0.'),
        findsOneWidget,
      );
      expect(writesOf(opened.app), isEmpty);
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('saisie complète : corps exact et toast', (tester) async {
      final opened = await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi(
          onWrite: (call) => {'data': invoiceJson(status: 'draft')},
        ),
      );
      await openSheet(tester);
      await pickRecipient(tester);
      await tester.enterText(inputByHint(sheetDescription), 'Honoraires');
      await tester.enterText(inputByHint(sheetQuantity), '2');
      await tester.enterText(inputByHint(fieldPrice), '150,00');
      await tester.pump();
      expect(find.text('Total HT'), findsOneWidget);
      await tapText(tester, 'Créer le brouillon');
      final post = writesOf(opened.app).single;
      expect(post.path, '$base/invoices');
      final body = post.body! as Map<String, Object?>;
      expect(body['recipient_party_id'], partyId);
      final line = (body['lines']! as List).single as Map<String, Object?>;
      expect(line['quantity_milli'], 2000);
      expect(line['unit_price'], 15000);
      expect(line['description'], 'Honoraires');
      expect(line['tax_rate_key'], 'fr_vat_normal');
      expect(
        find.text('Brouillon créé pour Camille Hernandez'),
        findsOneWidget,
      );
    });

    testWidgets('refus du serveur : message dans la feuille', (tester) async {
      await openInvoicing(
        tester,
        MoneyRoutes.invoices,
        server: InvoicingApi(
          onWrite: (call) => problem(
            422,
            'invoice_tax_rate_invalid',
            'Taux de TVA non autorisé.',
          ),
        ),
      );
      await openSheet(tester);
      await pickRecipient(tester);
      await tester.enterText(inputByHint(sheetDescription), 'Honoraires');
      await tester.enterText(inputByHint(fieldPrice), '150,00');
      await tapText(tester, 'Créer le brouillon');
      expect(find.textContaining('Taux de TVA non autorisé'), findsOneWidget);
      expect(find.text('Nouveau brouillon de facture'), findsOneWidget);
    });
  });
}

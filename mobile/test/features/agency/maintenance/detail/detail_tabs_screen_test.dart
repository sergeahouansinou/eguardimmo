import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/forms/select_field.dart';
import 'package:eguardimmo/features/agency/maintenance/detail/services/document_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_actions_api.dart';
import '../../../../helpers/agency_actions_harness.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/harness.dart';

Map<String, Object?> _invoiced({
  String? status,
  void Function(Map<String, Object?> data)? edit,
}) {
  final fixture = apiObject('agency/intervention_invoiced');
  final data = fixture['data']! as Map<String, Object?>;
  if (status != null) data['status'] = status;
  edit?.call(data);
  return fixture;
}

ActionsApi _server(Map<String, Object?> detail) {
  final server = ActionsApi()..detail = detail;
  final rates = apiFixture('agency/tax_rate_terms');
  server.script['GET /catalog/vocabularies/tax_rate/terms'] = [
    for (var i = 0; i < 10; i++) rates,
  ];
  return server;
}

class const _PdfPicker() extends DocumentPicker {
  @override
  Future<PickedDocument?> pickPdf() async => DocumentPicker.check(
    Uint8List.fromList('%PDF-1.4 test'.codeUnits),
    'devis.pdf',
  );
}

Future<(Harness, ActionsApi)> _open(
  WidgetTester tester,
  ActionsApi server, {
  String route = RouteName.agencyIntervention,
  Object? arguments = const ResourceArgs(interventionId),
  Size size = const Size(390, 3600),
  double textScale = 1,
}) async {
  final opened = await openIntervention(
    tester,
    server: server,
    size: size,
    textScale: textScale,
  );
  final plain =
      route == RouteName.agencyIntervention &&
      arguments is ResourceArgs &&
      arguments.tab == 0;
  if (!plain) {
    if (route == RouteName.agencyIntervention) {
      opened.$1.router.go(RouteName.agencyInterventions);
      await tester.pumpAndSettle();
    }
    opened.$1.router.go(route, arguments: arguments);
    await tester.pumpAndSettle();
  }
  return opened;
}

void main() {
  late DocumentPicker previous;
  setUp(() {
    previous = DocumentPicker.instance;
    DocumentPicker.instance = const _PdfPicker();
  });
  tearDown(() => DocumentPicker.instance = previous);

  group('onglets', () {
    testWidgets('six onglets, Résumé ouvert, tab ouvre l’onglet voulu', (
      tester,
    ) async {
      final (app, _) = await _open(tester, _server(_invoiced()));
      for (final label in [
        'Résumé',
        'Suivi',
        'Visites',
        'Devis',
        'Factures',
        'Fichiers',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.textContaining('12 rue du Port'), findsOneWidget);
      app.router.go(RouteName.agencyInterventions);
      await tester.pumpAndSettle();
      app.router.go(
        RouteName.agencyIntervention,
        arguments: const ResourceArgs(interventionId, tab: 4),
      );
      await tester.pumpAndSettle();
      expect(find.text('F-T1'), findsOneWidget);
    });

    testWidgets('320 px et texte agrandi : aucun onglet ne déborde', (
      tester,
    ) async {
      await _open(
        tester,
        _server(_invoiced()),
        size: const Size(320, 3600),
        textScale: 1.6,
      );
      for (final label in [
        'Résumé',
        'Suivi',
        'Visites',
        'Devis',
        'Factures',
        'Fichiers',
      ]) {
        await tapText(tester, label);
        expect(tester.takeException(), isNull, reason: label);
      }
    });
  });

  group('résumé', () {
    testWidgets('e-mail du prestataire : lien mailto ouvert', (tester) async {
      final server = _server(
        _invoiced(
          edit: (data) =>
              (data['supplier_contact']! as Map<String, Object?>)['email'] =
                  'plomb@exemple.fr',
        ),
      );
      final (app, _) = await _open(tester, server);
      await tapText(tester, 'E-mail');
      expect(
        app.opener.opened.single,
        Uri(scheme: 'mailto', path: 'plomb@exemple.fr'),
      );
    });

    testWidgets('numéro invalide : message, rien d’ouvert', (tester) async {
      final server = _server(
        _invoiced(
          edit: (data) =>
              (data['supplier_contact']! as Map<String, Object?>)['phone'] =
                  '12',
        ),
      );
      final (app, _) = await _open(tester, server);
      await tapText(tester, 'Appeler');
      expect(find.text('Numéro invalide'), findsOneWidget);
      expect(app.opener.opened, isEmpty);
    });

    testWidgets('engager sous urgence : motif obligatoire puis envoi', (
      tester,
    ) async {
      final server = _server(
        _invoiced(
          status: 'qualified',
          edit: (data) => data['invoices'] = <Object?>[],
        ),
      );
      final (app, _) = await _open(tester, server);
      await tapText(tester, 'Engager les travaux');
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is SelectField && w.label == 'Fondement',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Urgence').last);
      await tester.pumpAndSettle();
      await tapText(tester, 'Continuer');
      expect(find.text('Indiquez le motif de l’urgence.'), findsOneWidget);
      await tester.enterText(sheetField(), 'Fuite active');
      await tapText(tester, 'Continuer');
      expect(find.text('Engager les travaux ?'), findsOneWidget);
      expect(postsOf(app), isEmpty);
      await tapText(tester, 'Confirmer l’engagement');
      final post = postsOf(app).single;
      expect(post.path, '$interventionPath/engage');
      expect(post.body, {
        'lock_version': 8,
        'basis': 'emergency',
        'reason': 'Fuite active',
      });
      expect(find.text('Travaux engagés.'), findsOneWidget);
    });

    testWidgets('terminer : note trop courte refusée, puis envoi', (
      tester,
    ) async {
      final server = _server(_invoiced(status: 'in_progress'));
      final (app, _) = await _open(tester, server);
      await tapText(tester, 'Terminer l’intervention');
      await tapText(tester, 'Continuer');
      expect(postsOf(app), isEmpty);
      expect(find.text('Terminer cette intervention ?'), findsNothing);
      await tester.enterText(sheetField(), 'Joint remplacé, fuite stoppée.');
      await tapText(tester, 'Continuer');
      await tapText(tester, 'Confirmer la fin des travaux');
      final post = postsOf(app).single;
      expect(post.path, '$interventionPath/complete');
      expect((post.body! as Map)['note'], 'Joint remplacé, fuite stoppée.');
    });
  });

  group('visites', () {
    testWidgets('liste : statut, présence et contact', (tester) async {
      final (_, _) = await _open(
        tester,
        _server(_invoiced()),
        arguments: const ResourceArgs(interventionId, tab: 2),
      );
      expect(find.text('Effectuée'), findsOneWidget);
      expect(find.text('Présence requise'), findsOneWidget);
      expect(find.textContaining('Jean'), findsOneWidget);
    });

    testWidgets('deux visites ouvertes même prestataire, jour et créneau', (
      tester,
    ) async {
      final server = _server(
        _invoiced(
          status: 'scheduled',
          edit: (data) {
            final visits = data['visits']! as List<Object?>;
            final first = visits.first! as Map<String, Object?>;
            first['status'] = 'proposed';
            visits.add(
              Map<String, Object?>.from(first)
                ..['id'] = '01a29877-5d5f-7014-8fce-493d572f1f70',
            );
          },
        ),
      );
      await _open(
        tester,
        server,
        arguments: const ResourceArgs(interventionId, tab: 2),
      );
      expect(find.textContaining('Conflit'), findsNWidgets(2));
    });

    testWidgets('planifier : date requise, puis corps envoyé', (tester) async {
      final server = _server(_invoiced(status: 'approved'));
      final (app, _) = await _open(
        tester,
        server,
        arguments: const ResourceArgs(interventionId, tab: 2),
      );
      await tester.tap(find.byTooltip('Planifier une visite'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Continuer');
      expect(find.text('Choisissez la date de la visite.'), findsOneWidget);
      await tapText(tester, 'Choisir une date');
      await tapText(tester, 'OK');
      await tester.tap(
        find.byWidgetPredicate((w) => w is SelectField && w.label == 'Créneau'),
      );
      await tester.pumpAndSettle();
      await tapText(tester, 'Après-midi');
      await tapText(tester, 'Continuer');
      expect(find.text('Planifier cette visite ?'), findsOneWidget);
      expect(postsOf(app), isEmpty);
      await tapText(tester, 'Confirmer la planification');
      final post = postsOf(app).single;
      expect(post.path, '$interventionPath/visits');
      expect((post.body! as Map)['slot'], 'afternoon');
      expect(find.text('Visite planifiée.'), findsOneWidget);
    });
  });

  group('devis', () {
    testWidgets('liste : référence, statut et totaux', (tester) async {
      await _open(
        tester,
        _server(_invoiced()),
        arguments: const ResourceArgs(interventionId, tab: 3),
      );
      expect(find.text('T-1'), findsOneWidget);
      expect(find.textContaining('Joint'), findsOneWidget);
      expect(find.byTooltip('Nouveau devis'), findsOneWidget);
    });

    testWidgets('formulaire invalide : PDF absent, aucune requête', (
      tester,
    ) async {
      final (app, _) = await _open(
        tester,
        _server(_invoiced()),
        route: RouteName.agencyInterventionQuoteForm,
        arguments: const ResourceArgs(interventionId),
      );
      await tapText(tester, 'Enregistrer le devis');
      expect(find.text('Ajoutez le PDF du devis.'), findsOneWidget);
      expect(find.text('Enregistrer ce devis ?'), findsNothing);
      expect(postsOf(app), isEmpty);
    });

    testWidgets('ligne invalide : message sous la ligne', (tester) async {
      final (app, _) = await _open(
        tester,
        _server(_invoiced()),
        route: RouteName.agencyInterventionQuoteForm,
        arguments: const ResourceArgs(interventionId),
      );
      await tapText(tester, 'Choisir un PDF');
      await tester.enterText(find.byType(TextFormField).at(0), 'DEV-9');
      await tapText(tester, 'Enregistrer le devis');
      expect(find.text('Libellé requis.'), findsOneWidget);
      expect(postsOf(app), isEmpty);
    });

    testWidgets('formulaire valide : PDF déposé puis devis créé', (
      tester,
    ) async {
      final server = _server(_invoiced());
      final file =
          ((apiObject('agency/intervention_invoiced')['data']!
                      as Map<String, Object?>)['files']!
                  as List<Object?>)
              .first;
      server.script['POST /interventions/$interventionId/files'] = [
        {'data': file},
      ];
      final (app, _) = await _open(
        tester,
        server,
        route: RouteName.agencyInterventionQuoteForm,
        arguments: const ResourceArgs(interventionId),
      );
      await tapText(tester, 'Choisir un PDF');
      expect(find.text('devis.pdf'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'DEV-9');
      await _fillLine(tester, label: 'Joint', quantity: '2,5', price: '45');
      await tapText(tester, 'Enregistrer le devis');
      expect(find.text('Enregistrer ce devis ?'), findsOneWidget);
      expect(postsOf(app), isEmpty);
      await tapText(tester, 'Confirmer le devis');
      final posts = postsOf(app);
      expect(posts.map((c) => c.path), [
        '$interventionPath/files',
        '$interventionPath/quotes',
      ]);
      final body = posts.last.body! as Map<String, Object?>;
      expect(body['reference'], 'DEV-9');
      expect(body['file_id'], '01a29877-627c-71f7-8a13-79315fed6759');
      expect((body['lines']! as List).single, {
        'label': 'Joint',
        'quantity_milli': 2500,
        'unit': null,
        'unit_price': 4500,
        'tax_rate_key': 'fr_vat_normal',
      });
    });

    testWidgets('erreur de champ du serveur : sous le champ', (tester) async {
      final server = _server(_invoiced());
      final file =
          ((apiObject('agency/intervention_invoiced')['data']!
                      as Map<String, Object?>)['files']!
                  as List<Object?>)
              .first;
      server.script['POST /interventions/$interventionId/files'] = [
        {'data': file},
      ];
      server.script['POST /interventions/$interventionId/quotes'] = [
        problem(
          422,
          'validation_failed',
          'Données invalides.',
          fieldErrors: {
            'reference': ['Référence déjà utilisée.'],
          },
        ),
      ];
      await _open(
        tester,
        server,
        route: RouteName.agencyInterventionQuoteForm,
        arguments: const ResourceArgs(interventionId),
      );
      await tapText(tester, 'Choisir un PDF');
      await tester.enterText(find.byType(TextFormField).at(0), 'DEV-9');
      await _fillLine(tester, label: 'Joint', quantity: '1', price: '10');
      await tapText(tester, 'Enregistrer le devis');
      await tapText(tester, 'Confirmer le devis');
      expect(find.text('Référence déjà utilisée.'), findsOneWidget);
      expect(find.text('Devis enregistré.'), findsNothing);
    });

    testWidgets('comparaison : moins cher et écarts', (tester) async {
      final server = _server(
        _invoiced(
          edit: (data) {
            data['ceiling_amount'] = {'amount': 2800, 'currency': 'EUR'};
            final quotes = data['quotes']! as List<Object?>;
            quotes.add(
              Map<String, Object?>.from(quotes.first! as Map<String, Object?>)
                ..['id'] = '01a29877-64d1-739f-8887-ad51450e1d29'
                ..['reference'] = 'T-2'
                ..['total_gross'] = {'amount': 4000, 'currency': 'EUR'},
            );
          },
        ),
      );
      await _open(
        tester,
        server,
        route: RouteName.agencyInterventionQuoteCompare,
        arguments: const ResourceArgs(interventionId),
      );
      expect(find.text('Moins cher'), findsOneWidget);
      expect(find.text('T-1'), findsOneWidget);
      expect(find.text('T-2'), findsOneWidget);
      expect(
        find.textContaining('Écart avec le moins cher : Identique'),
        findsOneWidget,
      );
    });
  });

  group('factures', () {
    testWidgets('liste : numéro, ventilation, imputation et reste dû', (
      tester,
    ) async {
      await _open(
        tester,
        _server(_invoiced()),
        arguments: const ResourceArgs(interventionId, tab: 4),
      );
      expect(find.text('F-T1'), findsOneWidget);
      expect(find.textContaining('Imputation'), findsOneWidget);
      expect(find.text('Imputer'), findsOneWidget);
      expect(find.text('Régler'), findsOneWidget);
    });

    testWidgets('imputer : part supérieure au reste refusée', (tester) async {
      final (app, _) = await _open(
        tester,
        _server(_invoiced()),
        arguments: const ResourceArgs(interventionId, tab: 4),
      );
      await tapText(tester, 'Imputer');
      await tester.enterText(sheetField().first, '999');
      await tapText(tester, 'Continuer');
      expect(find.textContaining('dépasse le reste à imputer'), findsOneWidget);
      expect(postsOf(app), isEmpty);
    });

    testWidgets('régler : 2FA exigée, message du serveur affiché', (
      tester,
    ) async {
      final server = _server(_invoiced());
      server
          .script['POST /interventions/$interventionId/invoices/01a29877-a734-73ad-99e4-1c32215aee45/payments'] = [
        problem(
          403,
          'two_factor_required',
          'Authentification à deux facteurs requise.',
        ),
      ];
      final (app, _) = await _open(
        tester,
        server,
        arguments: const ResourceArgs(interventionId, tab: 4),
      );
      await tapText(tester, 'Régler');
      await tapText(tester, 'Continuer');
      await tapText(tester, 'Confirmer le règlement');
      expect(
        find.text('Authentification à deux facteurs requise.'),
        findsOneWidget,
      );
      expect(find.text('Règlement enregistré.'), findsNothing);
      expect(postsOf(app), hasLength(1));
    });

    testWidgets('enregistrer : PDF puis facture, clé dans le corps', (
      tester,
    ) async {
      final server = _server(_invoiced());
      final file =
          ((apiObject('agency/intervention_invoiced')['data']!
                      as Map<String, Object?>)['files']!
                  as List<Object?>)
              .first;
      server.script['POST /interventions/$interventionId/files'] = [
        {'data': file},
      ];
      final (app, _) = await _open(
        tester,
        server,
        route: RouteName.agencyInterventionInvoiceForm,
        arguments: const ResourceArgs(interventionId),
      );
      await tapText(tester, 'Choisir un PDF');
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'F-9');
      await tester.enterText(fields.at(1), '100');
      await tapText(tester, 'Calculer la TVA');
      await tapText(tester, 'Enregistrer la facture');
      expect(find.text('Enregistrer cette facture ?'), findsOneWidget);
      await tapText(tester, 'Confirmer la facture');
      final posts = postsOf(app);
      expect(posts.map((c) => c.path), [
        '$interventionPath/files',
        '$interventionPath/invoices',
      ]);
      final body = posts.last.body! as Map<String, Object?>;
      expect(body['number'], 'F-9');
      expect(body['idempotency_key'], isNotEmpty);
      expect(posts.last.headers?['Idempotency-Key'], isNull);
      expect((body['taxes']! as List).single, {
        'tax_rate_key': 'fr_vat_normal',
        'base': 10000,
        'tax': 2000,
      });
    });

    testWidgets('numéro refusé par le serveur : sous le champ', (tester) async {
      final server = _server(_invoiced());
      final file =
          ((apiObject('agency/intervention_invoiced')['data']!
                      as Map<String, Object?>)['files']!
                  as List<Object?>)
              .first;
      server.script['POST /interventions/$interventionId/files'] = [
        {'data': file},
      ];
      server.script['POST /interventions/$interventionId/invoices'] = [
        problem(
          422,
          'validation_failed',
          'Données invalides.',
          fieldErrors: {
            'number': ['Numéro déjà utilisé.'],
          },
        ),
      ];
      await _open(
        tester,
        server,
        route: RouteName.agencyInterventionInvoiceForm,
        arguments: const ResourceArgs(interventionId),
      );
      await tapText(tester, 'Choisir un PDF');
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'F-1');
      await tester.enterText(fields.at(1), '100');
      await tapText(tester, 'Calculer la TVA');
      await tapText(tester, 'Enregistrer la facture');
      await tapText(tester, 'Confirmer la facture');
      expect(find.text('Numéro déjà utilisé.'), findsOneWidget);
    });
  });

  group('fichiers', () {
    testWidgets('documents listés, partage propriétaire en PATCH', (
      tester,
    ) async {
      final server = _server(_invoiced());
      final file =
          ((apiObject('agency/intervention_invoiced')['data']!
                      as Map<String, Object?>)['files']!
                  as List<Object?>)
              .first;
      server.script['PATCH /interventions/$interventionId/files/01a29877-627c-71f7-8a13-79315fed6759'] =
          [
            {'data': file},
          ];
      final (app, _) = await _open(
        tester,
        server,
        arguments: const ResourceArgs(interventionId, tab: 5),
      );
      expect(find.text('doc.pdf'), findsWidgets);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      final patch = app.api.calls.singleWhere((c) => c.method == 'PATCH');
      expect(patch.body, {'visible_to_owner': true});
    });
  });
}

Future<void> _fillLine(
  WidgetTester tester, {
  required String label,
  required String quantity,
  required String price,
}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(2), label);
  await tester.enterText(fields.at(3), quantity);
  await tester.enterText(fields.at(5), price);
  await tester.pumpAndSettle();
}

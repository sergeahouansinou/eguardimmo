import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:eguardimmo/features/agency/money/charges/charges_route_names.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/widgets/form/choice_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fakes.dart';
import '../../../../../helpers/harness.dart';
import '../../../../../helpers/wheel.dart';
import '../../select_helper.dart';
import '../regularization/regularization_fixtures.dart';
import '../regularization/regularization_harness.dart';
import 'expenses_fixtures.dart';
import 'expenses_harness.dart';

Future<(Harness, ExpensesApi)> _open(
  WidgetTester tester, {
  ExpensesApi? server,
  Size size = const Size(320, 1400),
  double textScale = 1,
  FakePhotoPicker? photos,
  FakeAttachmentPicker? files,
  bool accountant = false,
}) async {
  final api = server ?? ExpensesApi();
  if (accountant) api.base.roles = 'agency/roles_accountant';
  return openExpenses(
    tester,
    ChargesRoutes.expenseNew,
    server: api,
    size: size,
    textScale: textScale,
    photoPicker: photos,
    attachmentPicker: files,
  );
}

Finder _hint(String hint) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.hintText == hint,
);

Finder _amount(int index) => _hint('0,00').at(index);

Future<void> _pickDay(WidgetTester tester, String label, String day) async {
  final field = find.bySemanticsLabel(RegExp('^$label :'));
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  final shown = wheelDate(tester);
  await pickOnWheel(tester, DateTime(shown.year, shown.month, int.parse(day)));
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Future<void> _fillCommon(WidgetTester tester) async {
  await choose(tester, 'Bien', 'Résidence Roy');
  await choose(tester, 'Type de dépense', 'Eau');
  await _type(tester, _hint('Ex. Plomberie Lecoq'), 'Plomberie Lecoq');
  await _pickDay(tester, 'Date de la pièce', '3');
  await _pickDay(tester, 'Service du', '1');
  await _pickDay(tester, 'Service jusqu’au', '30');
  await _type(tester, _amount(0), '1500,00');
}

Future<void> _save(WidgetTester tester) =>
    tapButton(tester, 'Enregistrer la dépense');

List<RecordedCall> _posts(Harness app) => [
  for (final call in app.api.calls)
    if (call.method == 'POST') call,
];

void main() {
  group('affichage', () {
    testWidgets('blocs, libellés et compteur de champs requis à 320 px', (
      tester,
    ) async {
      await _open(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Nouvelle dépense'), findsOneWidget);
      expect(find.text('Photo de facture'), findsOneWidget);
      expect(find.text('E-mail reçu'), findsOneWidget);
      expect(find.text('Refaire'), findsOneWidget);
      expect(find.text('Nature de la pièce'), findsOneWidget);
      expect(find.text('Dépense payée'), findsOneWidget);
      expect(find.text('Relevé du syndic'), findsOneWidget);
      await expectOptions(
        tester,
        'Bien',
        present: ['Résidence Roy', 'Villa des Pins'],
      );
      await expectOptions(
        tester,
        'Type de dépense',
        present: ['Eau'],
        absent: ['Charges de copropriété'],
      );
      expect(find.textContaining('Date de la pièce'), findsOneWidget);
      expect(find.text('Payée le'), findsOneWidget);
      expect(find.textContaining('Service du'), findsOneWidget);
      expect(find.textContaining('Montant TTC (€)'), findsOneWidget);
      expect(find.text('dont TVA (€)'), findsOneWidget);
      expect(
        find.text('Charge récupérable auprès du locataire'),
        findsOneWidget,
      );
      expect(find.textContaining('Mode de règlement'), findsOneWidget);
      expect(find.text('7 '), findsNothing);
      expect(find.textContaining('champs requis'), findsOneWidget);
      expect(find.text('Référence de la pièce'), findsNothing);
      expect(
        find.text('Ajouter des détails · 1 champ facultatif'),
        findsOneWidget,
      );
    });

    testWidgets(
      'texte à 200 % sur 320 px : aucun débordement, erreurs comprises',
      (tester) async {
        await _open(tester, size: const Size(320, 640), textScale: 2);
        expect(tester.takeException(), isNull);
        await _save(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Corrigez les champs signalés.'), findsOneWidget);
      },
    );

    testWidgets(
      'gestionnaire : seul le règlement « payée par le propriétaire »',
      (tester) async {
        await _open(tester);
        await expectOptions(
          tester,
          'Mode de règlement',
          present: ['Payée par le propriétaire'],
          absent: [
            'Fonds du mandant',
            'Avance sur fonds propres',
            'Banque',
            'Espèces',
          ],
        );
      },
    );

    testWidgets('comptable : trois règlements, note de seconde validation', (
      tester,
    ) async {
      await _open(tester, accountant: true);
      await expectOptions(
        tester,
        'Mode de règlement',
        present: [
          'Fonds du mandant',
          'Avance sur fonds propres',
          'Payée par le propriétaire',
        ],
      );
      expect(find.textContaining('seconde validation'), findsOneWidget);
      await choose(tester, 'Mode de règlement', 'Avance sur fonds propres');
      expect(find.textContaining('seconde validation'), findsNothing);
    });

    testWidgets('« Ajouter des détails » révèle la référence', (tester) async {
      await _open(tester);
      await tapText(tester, 'Ajouter des détails · 1 champ facultatif');
      expect(find.text('Référence de la pièce'), findsOneWidget);
      expect(find.textContaining('Ajouter des détails'), findsNothing);
    });
  });

  group('validation', () {
    testWidgets('champs obligatoires signalés, aucun envoi', (tester) async {
      final (app, _) = await _open(tester);
      await _save(tester);
      expect(find.text('Choisissez le bien.'), findsOneWidget);
      expect(find.text('Choisissez le type de dépense.'), findsOneWidget);
      expect(find.text('Indiquez le bénéficiaire.'), findsOneWidget);
      expect(find.text('Indiquez la date de la pièce.'), findsOneWidget);
      expect(
        find.text('Indiquez le début et la fin du service.'),
        findsOneWidget,
      );
      expect(find.text('Le montant doit être supérieur à 0.'), findsOneWidget);
      expect(
        find.text('Une pièce justificative est obligatoire.'),
        findsOneWidget,
      );
      expect(find.text('Corrigez les champs signalés.'), findsOneWidget);
      expect(_posts(app), isEmpty);
    });

    testWidgets('TVA supérieure au montant TTC', (tester) async {
      await _open(tester);
      await _type(tester, _amount(0), '100');
      await _type(tester, _amount(1), '120');
      await _save(tester);
      expect(
        find.text('La TVA ne peut pas dépasser le montant TTC.'),
        findsOneWidget,
      );
    });

    testWidgets('récupérable : part et rubrique requises, plafonnées', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.byType(SwitchRow));
      await tester.pumpAndSettle();
      expect(find.textContaining('Part récupérable (€)'), findsOneWidget);
      expect(find.textContaining('Rubrique récupérable'), findsOneWidget);
      await expectOptions(
        tester,
        'Rubrique récupérable',
        present: ['Chauffage'],
      );
      await _type(tester, _amount(0), '100');
      await _type(tester, _amount(2), '150');
      await _save(tester);
      expect(
        find.text('La part récupérable ne peut pas dépasser le montant.'),
        findsOneWidget,
      );
      expect(
        find.text('Choisissez la rubrique récupérable de la liste.'),
        findsOneWidget,
      );
      await tester.tap(find.byType(SwitchRow));
      await tester.pumpAndSettle();
      expect(find.textContaining('Part récupérable (€)'), findsNothing);
    });

    testWidgets('l’interrupteur annonce son nom et son état', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      final node = tester.getSemantics(find.byType(SwitchRow));
      expect(node.label, 'Charge récupérable');
      expect(node.getSemanticsData().hasAction(ui.SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    testWidgets('service qui finit avant de commencer', (tester) async {
      await _open(tester);
      await _pickDay(tester, 'Service du', '20');
      await _pickDay(tester, 'Service jusqu’au', '5');
      await _save(tester);
      expect(
        find.text('La fin du service doit suivre son début.'),
        findsOneWidget,
      );
    });

    testWidgets('paiement avant la pièce', (tester) async {
      await _open(tester);
      await _pickDay(tester, 'Date de la pièce', '10');
      await _pickDay(tester, 'Payée le', '2');
      await _save(tester);
      expect(
        find.text('La date de paiement doit suivre la date de la pièce.'),
        findsOneWidget,
      );
    });
  });

  group('enregistrement', () {
    testWidgets(
      'comptable : JSON en entiers, fin de service exclue, retour liste',
      (tester) async {
        final (app, _) = await _open(tester, accountant: true);
        await _fillCommon(tester);
        await choose(tester, 'Mode de règlement', 'Avance sur fonds propres');
        expect(
          find.text('Tous les champs requis sont remplis'),
          findsOneWidget,
        );
        await _save(tester);
        final post = app.api.calls.singleWhere((c) => c.method == 'POST');
        expect(post.path, expensesPath);
        expect(post.headers!['Idempotency-Key'], isNotEmpty);
        final body = post.body! as Map<String, Object?>;
        expect(body['total_gross'], 150000);
        expect(body['property_id'], propertyId);
        expect(body['category_term_id'], categoryId);
        expect(body['kind'], 'payment');
        expect(body['settlement'], 'own_funds_advance');
        expect(body['payee_label'], 'Plomberie Lecoq');
        expect(body['document_on'], '2026-11-03');
        expect(body['service_from'], '2026-11-01');
        expect(body['service_to'], '2026-12-01');
        expect(body.containsKey('currency'), isFalse);
        expect(body.containsKey('status'), isFalse);
        expect(find.text('Dépense enregistrée'), findsOneWidget);
        expect(find.text('Dépenses'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('dépense en attente de validation : le dit', (tester) async {
      final server = ExpensesApi()
        ..created = expenseRecord(
          id: newExpenseId,
          status: 'pending_approval',
          posted: false,
        );
      await _open(tester, server: server, accountant: true);
      await _fillCommon(tester);
      await choose(tester, 'Mode de règlement', 'Avance sur fonds propres');
      await _save(tester);
      expect(
        find.text('Dépense enregistrée, en attente de validation'),
        findsOneWidget,
      );
    });

    testWidgets('gestionnaire : photo jointe, envoi multipart', (tester) async {
      final photos = FakePhotoPicker((bytes: pngHeader(), name: 'IMG_1.png'));
      final (app, _) = await _open(tester, photos: photos);
      await _fillCommon(tester);
      await tapText(tester, 'Joindre un justificatif');
      await tapText(tester, 'Choisir une image');
      expect(find.text('IMG_1.png'), findsOneWidget);
      await _save(tester);
      final post = app.api.calls.singleWhere((c) => c.method == 'POST');
      final form = post.body! as FormData;
      final fields = {for (final f in form.fields) f.key: f.value};
      expect(fields['settlement'], 'paid_by_owner');
      expect(fields['total_gross'], '150000');
      expect(form.files.single.key, 'document');
      expect(form.files.single.value.filename, 'justificatif.png');
      expect(find.text('Dépense enregistrée'), findsOneWidget);
    });

    testWidgets('référence saisie dans les détails envoyée', (tester) async {
      final (app, _) = await _open(tester, accountant: true);
      await tapText(tester, 'Ajouter des détails · 1 champ facultatif');
      await _type(tester, _hint('N° de facture'), 'F-2026-014');
      await _fillCommon(tester);
      await choose(tester, 'Mode de règlement', 'Avance sur fonds propres');
      await _save(tester);
      final post = app.api.calls.singleWhere((c) => c.method == 'POST');
      expect((post.body! as Map<String, Object?>)['reference'], 'F-2026-014');
    });

    testWidgets('récupérable : part et rubrique envoyées', (tester) async {
      final photos = FakePhotoPicker((bytes: pngHeader(), name: 'IMG_1.png'));
      final (app, _) = await _open(tester, accountant: true, photos: photos);
      await _fillCommon(tester);
      await choose(tester, 'Mode de règlement', 'Avance sur fonds propres');
      await tester.tap(find.byType(SwitchRow));
      await tester.pumpAndSettle();
      await _type(tester, _amount(2), '1200,00');
      await choose(tester, 'Rubrique récupérable', 'Chauffage');
      await tapText(tester, 'Joindre un justificatif');
      await tapText(tester, 'Choisir une image');
      await _save(tester);
      final post = app.api.calls.singleWhere((c) => c.method == 'POST');
      final fields = {
        for (final f in (post.body! as FormData).fields) f.key: f.value,
      };
      expect(fields['recoverable_amount'], '120000');
      expect(fields['recoverable_rubric'], 'heating');
    });

    testWidgets(
      'relevé du syndic : catégorie verrouillée, lot, règlement « none »',
      (tester) async {
        final files = FakeAttachmentPicker([
          (
            bytes: Uint8List.fromList('%PDF-1.4 releve'.codeUnits),
            name: 'releve.pdf',
            mimeType: 'application/pdf',
          ),
        ]);
        final (app, _) = await _open(tester, files: files);
        await tapText(tester, 'Relevé du syndic');
        expect(find.text('Charges de copropriété'), findsOneWidget);
        expect(find.text('Eau'), findsNothing);
        expect(find.textContaining('Mode de règlement'), findsNothing);
        expect(find.textContaining('Lot'), findsOneWidget);
        await choose(tester, 'Bien', 'Résidence Roy');
        await choose(tester, 'Lot', 'Apt 3B');
        await _type(tester, _hint('Ex. Plomberie Lecoq'), 'Syndic Martin');
        await _pickDay(tester, 'Date de la pièce', '3');
        await _pickDay(tester, 'Service du', '1');
        await _pickDay(tester, 'Service jusqu’au', '30');
        await _type(tester, _amount(0), '800');
        await tapText(tester, 'Joindre un justificatif');
        await tapText(tester, 'Choisir un fichier PDF');
        await _save(tester);
        final post = app.api.calls.singleWhere((c) => c.method == 'POST');
        final fields = {
          for (final f in (post.body! as FormData).fields) f.key: f.value,
        };
        expect(fields['kind'], 'co_ownership_statement');
        expect(fields['settlement'], 'none');
        expect(fields['unit_id'], unitA);
        expect(fields['category_term_id'], statementCategoryId);
        expect(fields['total_gross'], '80000');
      },
    );

    testWidgets('relevé du syndic sans lot : signalé', (tester) async {
      await _open(tester);
      await tapText(tester, 'Relevé du syndic');
      await _save(tester);
      expect(find.text('Choisissez le lot du relevé.'), findsOneWidget);
    });

    testWidgets('refus 422 : message du champ et bandeau', (tester) async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses'] = [
          refusal(
            422,
            'validation_failed',
            'Les données sont invalides.',
            fieldErrors: {
              'category_term_id': [
                'Cette catégorie n’est pas récupérable sur le locataire.',
              ],
            },
          ),
        ];
      await _open(tester, server: server, accountant: true);
      await _fillCommon(tester);
      await choose(tester, 'Mode de règlement', 'Avance sur fonds propres');
      await _save(tester);
      expect(
        find.text('Cette catégorie n’est pas récupérable sur le locataire.'),
        findsWidgets,
      );
      expect(
        find.textContaining('Les données sont invalides.'),
        findsOneWidget,
      );
      expect(find.text('Nouvelle dépense'), findsOneWidget);
    });

    testWidgets('refus 409 de doublon : message affiché, rien d’enregistré', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses'] = [
          refusal(409, 'duplicate_expense', 'Cette dépense existe déjà.'),
        ];
      await _open(tester, server: server, accountant: true);
      await _fillCommon(tester);
      await choose(tester, 'Mode de règlement', 'Avance sur fonds propres');
      await _save(tester);
      expect(find.textContaining('Cette dépense existe déjà.'), findsOneWidget);
      expect(find.text('Dépense enregistrée'), findsNothing);
    });
  });

  group('remplir plus vite', () {
    testWidgets(
      '« Refaire » reprend la dernière dépense, « Annuler » la retire',
      (tester) async {
        await _open(tester);
        await tapText(tester, 'Refaire');
        expect(
          find.text('Dernière dépense reprise : bien, type et bénéficiaire.'),
          findsOneWidget,
        );
        expect(find.text('Veolia Eau'), findsOneWidget);
        await tapText(tester, 'Annuler');
        expect(find.text('Veolia Eau'), findsNothing);
        expect(
          find.text('Dernière dépense reprise : bien, type et bénéficiaire.'),
          findsNothing,
        );
      },
    );

    testWidgets('« Refaire » sans dépense précédente', (tester) async {
      final server = ExpensesApi()..register = pageOf([]);
      await _open(tester, server: server);
      await tapText(tester, 'Refaire');
      expect(
        find.text('Aucune dépense précédente à reprendre.'),
        findsOneWidget,
      );
    });

    testWidgets('« Refaire » en panne : message du serveur', (tester) async {
      final server = ExpensesApi()
        ..script['GET /charges/expenses'] = [
          for (var attempt = 0; attempt < 3; attempt++)
            refusal(503, 'unavailable', 'Service momentanément indisponible.'),
        ];
      await _open(tester, server: server);
      await tapText(tester, 'Refaire');
      expect(find.text('Service momentanément indisponible.'), findsOneWidget);
    });

    testWidgets('« Photo de facture » joint la photo comme justificatif', (
      tester,
    ) async {
      final photos = FakePhotoPicker((bytes: pngHeader(), name: 'IMG_1.png'));
      await _open(tester, photos: photos);
      await tapText(tester, 'Photo de facture');
      expect(photos.sources.single.name, 'camera');
      expect(find.text('Photo jointe comme justificatif.'), findsOneWidget);
      expect(find.text('IMG_1.png'), findsOneWidget);
      await tapText(tester, 'Annuler');
      expect(find.text('IMG_1.png'), findsNothing);
    });

    testWidgets('« E-mail reçu » : PDF joint, fichier illisible refusé', (
      tester,
    ) async {
      final files = FakeAttachmentPicker([
        (
          bytes: Uint8List.fromList('%PDF-1.4 mail'.codeUnits),
          name: 'mail.pdf',
          mimeType: 'application/pdf',
        ),
      ]);
      await _open(tester, files: files);
      await tapText(tester, 'E-mail reçu');
      expect(find.text('mail.pdf'), findsOneWidget);
      files.next = [
        (
          bytes: Uint8List.fromList([1, 2, 3]),
          name: 'x.pdf',
          mimeType: 'application/pdf',
        ),
      ];
      await tapText(tester, 'E-mail reçu');
      expect(find.textContaining('Format non pris en charge'), findsOneWidget);
    });

    testWidgets('justificatif retiré depuis la ligne du fichier', (
      tester,
    ) async {
      final photos = FakePhotoPicker((bytes: pngHeader(), name: 'IMG_1.png'));
      await _open(tester, photos: photos);
      await tapText(tester, 'Joindre un justificatif');
      await tapText(tester, 'Choisir une image');
      await tester.tap(find.byTooltip('Retirer le justificatif'));
      await tester.pumpAndSettle();
      expect(find.text('IMG_1.png'), findsNothing);
      expect(find.text('Joindre un justificatif'), findsOneWidget);
    });
  });
}

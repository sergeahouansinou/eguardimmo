import 'dart:typed_data';

import 'package:eguardimmo/features/agency/money/charges/charges_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fakes.dart';
import '../../../../../helpers/harness.dart';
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
}) async {
  final (app, api) = await openExpenses(
    tester,
    ChargesRoutes.expense,
    arguments: args(expenseId),
    server: server,
    size: size,
    textScale: textScale,
    photoPicker: photos,
    attachmentPicker: files,
  );
  return (app, api);
}

Finder _reasonField() =>
    find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));

void main() {
  group('contenu', () {
    testWidgets('fiche d’une dépense enregistrée', (tester) async {
      await _open(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Eau'), findsOneWidget);
      expect(find.text('Enregistrée'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsOneWidget);
      expect(find.text('Veolia Eau'), findsOneWidget);
      expect(find.text('Montant TTC'), findsOneWidget);
      expect(find.textContaining(RegExp(r'1\D500,00')), findsOneWidget);
      expect(find.text('Pièce du'), findsOneWidget);
      expect(find.text('Banque'), findsOneWidget);
      expect(find.text('Passée au grand livre'), findsOneWidget);
      expect(find.textContaining('ne se modifie plus'), findsOneWidget);
      expect(find.text('Justificatifs'), findsOneWidget);
      expect(find.text('Justificatif 1'), findsOneWidget);
      expect(find.text('Ajouter un justificatif'), findsOneWidget);
      expect(find.text('Enregistrer le justificatif'), findsOneWidget);
      expect(find.text('Annuler cette dépense'), findsOneWidget);
      expect(find.text('Valider la dépense'), findsNothing);
    });

    testWidgets('le lot du bien est nommé quand la dépense en a un', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..expense = (expenseRecord()..['unit_id'] = unitA);
      await _open(tester, server: server);
      expect(find.text('Résidence Roy · Apt 3B'), findsOneWidget);
    });

    testWidgets('320 px et texte à 200 % : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 640), textScale: 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans justificatif : le dit', (tester) async {
      final server = ExpensesApi()..expense = expenseRecord(files: const []);
      await _open(tester, server: server);
      expect(find.text('Aucun justificatif joint.'), findsOneWidget);
    });

    testWidgets('dépense annulée : motif affiché, plus aucune action', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..expense = expenseRecord(
          status: 'cancelled',
          cancelReason: 'Doublon',
          posted: false,
        );
      await _open(tester, server: server);
      expect(find.text('Annulée'), findsOneWidget);
      expect(find.text('Motif'), findsOneWidget);
      expect(find.text('Doublon'), findsOneWidget);
      expect(find.text('Annuler cette dépense'), findsNothing);
      expect(find.text('Ajouter un justificatif'), findsNothing);
      expect(find.text('Enregistrer le justificatif'), findsNothing);
      expect(find.textContaining('ne se modifie plus'), findsNothing);
    });

    testWidgets('sans droit d’écriture : consultation seule', (tester) async {
      final server = ExpensesApi()..readOnly = true;
      await _open(tester, server: server);
      expect(find.text('Justificatif 1'), findsOneWidget);
      expect(find.text('Annuler cette dépense'), findsNothing);
      expect(find.text('Ajouter un justificatif'), findsNothing);
    });

    testWidgets('panne serveur : message et reprise', (tester) async {
      final server = ExpensesApi()
        ..script['GET /charges/expenses/$expenseId'] = [
          refusal(503, 'unavailable', 'Service momentanément indisponible.'),
        ];
      await _open(tester, server: server);
      expect(
        find.textContaining('Service momentanément indisponible'),
        findsOneWidget,
      );
      await tapText(tester, 'Réessayer');
      expect(find.text('Veolia Eau'), findsOneWidget);
    });

    testWidgets('identifiant invalide : aucun appel', (tester) async {
      final (app, _) = await openExpenses(
        tester,
        ChargesRoutes.expense,
        arguments: args('../x'),
      );
      expect(app.api.calls.where((c) => c.path.endsWith('/x')), isEmpty);
    });
  });

  group('validation', () {
    testWidgets('en attente : proposée seulement au rôle autorisé', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..expense = expenseRecord(status: 'pending_approval', posted: false);
      await _open(tester, server: server);
      expect(find.text('En attente de validation'), findsOneWidget);
      expect(find.text('Aucune écriture'), findsOneWidget);
      expect(find.textContaining('seconde validation'), findsOneWidget);
      expect(find.text('Valider la dépense'), findsNothing);
    });

    testWidgets('un comptable valide : confirmation puis POST', (tester) async {
      final server = ExpensesApi()
        ..expense = expenseRecord(status: 'pending_approval', posted: false);
      server.base.roles = 'agency/roles_accountant';
      final (app, _) = await _open(tester, server: server);
      await tapButton(tester, 'Valider la dépense');
      await tester.tap(find.widgetWithText(InkWell, 'Valider').last);
      await tester.pumpAndSettle();
      final posts = app.api.calls.where(
        (c) => c.method == 'POST' && c.path.endsWith('/approve'),
      );
      expect(posts, hasLength(1));
      expect(posts.single.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Dépense validée'), findsOneWidget);
      expect(find.text('Enregistrée'), findsOneWidget);
    });
  });

  group('annulation', () {
    testWidgets('motif trop court refusé, puis envoyé', (tester) async {
      final (app, _) = await _open(tester);
      await tapText(tester, 'Annuler cette dépense');
      expect(
        find.textContaining('sera extournée au grand livre. Cette action est'),
        findsOneWidget,
      );
      await tester.enterText(_reasonField(), 'x');
      await tester.tap(find.text('Oui, annuler'));
      await tester.pumpAndSettle();
      expect(
        find.text('Le motif doit contenir au moins 3 caractères.'),
        findsOneWidget,
      );
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
      await tester.enterText(_reasonField(), 'Montant erroné');
      await tester.tap(find.text('Oui, annuler'));
      await tester.pumpAndSettle();
      final cancel = app.api.calls.singleWhere((c) => c.method == 'POST');
      expect(cancel.path, '$expensesPath/$expenseId/cancel');
      expect(cancel.body, {'reason': 'Montant erroné'});
      expect(cancel.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Dépense annulée, écriture extournée'), findsOneWidget);
      expect(find.text('Annulée'), findsOneWidget);
    });

    testWidgets('refusée par le serveur : message affiché', (tester) async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses/$expenseId/cancel'] = [
          twoFactorRequired(),
        ];
      await _open(tester, server: server);
      await tapText(tester, 'Annuler cette dépense');
      await tester.enterText(_reasonField(), 'Montant erroné');
      await tester.tap(find.text('Oui, annuler'));
      await tester.pumpAndSettle();
      expect(find.textContaining('double authentification'), findsOneWidget);
      expect(find.text('Annuler cette dépense'), findsOneWidget);
    });

    testWidgets('« Non » ne change rien', (tester) async {
      final (app, _) = await _open(tester);
      await tapText(tester, 'Annuler cette dépense');
      await tester.tap(find.text('Non'));
      await tester.pumpAndSettle();
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });
  });

  group('justificatif', () {
    testWidgets('photo : à enregistrer, puis envoi multipart et relecture', (
      tester,
    ) async {
      final photos = FakePhotoPicker((bytes: pngHeader(), name: 'IMG_1.png'));
      final (app, _) = await _open(tester, photos: photos);
      await tapText(tester, 'Ajouter un justificatif');
      await tapText(tester, 'Choisir une image');
      expect(photos.sources, hasLength(1));
      expect(find.text('IMG_1.png'), findsOneWidget);
      expect(find.textContaining('à enregistrer'), findsOneWidget);
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
      await tapText(tester, 'Enregistrer le justificatif');
      final upload = app.api.calls.singleWhere((c) => c.method == 'POST');
      expect(upload.path, '$expensesPath/$expenseId/files');
      expect(upload.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Justificatif enregistré'), findsOneWidget);
      expect(find.textContaining('à enregistrer'), findsNothing);
      expect(app.api.calls.last.method, 'GET');
    });

    testWidgets('PDF choisi dans les fichiers', (tester) async {
      final files = FakeAttachmentPicker([
        (
          bytes: Uint8List.fromList('%PDF-1.4 facture'.codeUnits),
          name: 'facture.pdf',
          mimeType: 'application/pdf',
        ),
      ]);
      final (app, _) = await _open(tester, files: files);
      await tapText(tester, 'Ajouter un justificatif');
      await tapText(tester, 'Choisir un fichier PDF');
      expect(files.calls, 1);
      expect(find.text('facture.pdf'), findsOneWidget);
      await tapText(tester, 'Enregistrer le justificatif');
      expect(app.api.calls.where((c) => c.method == 'POST'), hasLength(1));
    });

    testWidgets('retirer le fichier en attente', (tester) async {
      final photos = FakePhotoPicker((bytes: pngHeader(), name: 'IMG_1.png'));
      await _open(tester, photos: photos);
      await tapText(tester, 'Ajouter un justificatif');
      await tapText(tester, 'Choisir une image');
      await tester.tap(find.byTooltip('Retirer le fichier'));
      await tester.pumpAndSettle();
      expect(find.text('IMG_1.png'), findsNothing);
      expect(find.text('Ajouter un justificatif'), findsOneWidget);
    });

    testWidgets('enregistrer sans fichier : message, aucun envoi', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await tapText(tester, 'Enregistrer le justificatif');
      expect(
        find.text('Joignez un fichier PDF ou une image (10 Mo maximum).'),
        findsOneWidget,
      );
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('fichier qui n’est ni PDF ni image : refusé sans envoi', (
      tester,
    ) async {
      final photos = FakePhotoPicker((
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        name: 'a.png',
      ));
      final (app, _) = await _open(tester, photos: photos);
      await tapText(tester, 'Ajouter un justificatif');
      await tapText(tester, 'Choisir une image');
      expect(find.textContaining('Format non pris en charge'), findsOneWidget);
      expect(find.text('a.png'), findsNothing);
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('fichier de plus de 10 Mo : refusé', (tester) async {
      final heavy = Uint8List(10 * 1024 * 1024 + 1)
        ..setAll(0, '%PDF-1.4'.codeUnits);
      final files = FakeAttachmentPicker([
        (bytes: heavy, name: 'gros.pdf', mimeType: 'application/pdf'),
      ]);
      await _open(tester, files: files);
      await tapText(tester, 'Ajouter un justificatif');
      await tapText(tester, 'Choisir un fichier PDF');
      expect(find.text('Le fichier dépasse 10 Mo.'), findsOneWidget);
    });

    testWidgets('envoi refusé par le serveur : message, fichier conservé', (
      tester,
    ) async {
      final server = ExpensesApi()
        ..script['POST /charges/expenses/$expenseId/files'] = [
          refusal(
            422,
            'validation_failed',
            'Le fichier est illisible.',
            fieldErrors: {
              'file': ['Le fichier est illisible.'],
            },
          ),
        ];
      final photos = FakePhotoPicker((bytes: pngHeader(), name: 'IMG_1.png'));
      await _open(tester, server: server, photos: photos);
      await tapText(tester, 'Ajouter un justificatif');
      await tapText(tester, 'Choisir une image');
      await tapText(tester, 'Enregistrer le justificatif');
      expect(find.textContaining('Le fichier est illisible.'), findsOneWidget);
      expect(find.text('IMG_1.png'), findsOneWidget);
    });
  });
}

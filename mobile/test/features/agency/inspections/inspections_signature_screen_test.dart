import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/inspections/widgets/signature_pad.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'inspections_harness.dart';

Future<(Harness, InspectionsApi)> _open(
  WidgetTester tester, {
  InspectionsApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
  bool signed = false,
}) => openInspections(
  tester,
  signatureRoute,
  arguments: const ResourceArgs(entryId),
  server:
      server ??
      (InspectionsApi()
        ..entry = signed
            ? 'inspection_recorded_show'
            : 'inspection_in_progress'),
  size: size,
  textScale: textScale,
  photo: (bytes: photoPng, name: 'identite.png'),
);

Future<void> _scribble(WidgetTester tester) async {
  final pad = find.byType(SignaturePad);
  final gesture = await tester.startGesture(tester.getCenter(pad));
  await gesture.moveBy(const Offset(40, 10));
  await gesture.moveBy(const Offset(-20, 30));
  await gesture.up();
  await tester.pump();
}

Future<void> _toSignatures(WidgetTester tester) async {
  await tester.enterText(
    find.byType(EditableText).at(2),
    'denise@example.test',
  );
  await tapText(tester, 'Continuer vers les signatures');
}

Future<void> _confirm(WidgetTester tester) async {
  final button = find.text('Confirmer la signature');
  await tester.ensureVisible(button);
  await tester.runAsync(() async {
    await tester.tap(button);
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await settleReal(tester);
}

void main() {
  setUpInspections();

  group('informations du client', () {
    testWidgets('étape 1 : champs repris du locataire, pièce d’identité', (
      tester,
    ) async {
      await _open(tester);
      for (final text in [
        'Signature',
        'Informations du client',
        'Renseignez le client présent pour l’état des lieux.',
        'Pièce d’identité (facultatif)',
        'Ajouter une photo de la carte d’identité',
        'Continuer vers les signatures',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      final fields = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .map((f) => f.controller.text)
          .toList();
      expect(fields, ['Denise', 'Pichon', '']);
    });

    testWidgets('e-mail invalide : message, on reste à l’étape 1', (
      tester,
    ) async {
      await _open(tester);
      await tapText(tester, 'Continuer vers les signatures');
      expect(find.text('Adresse e-mail invalide.'), findsOneWidget);
      expect(find.text('Informations du client'), findsOneWidget);
    });

    testWidgets('pièce d’identité : ajout puis retrait', (tester) async {
      await _open(tester);
      await tapText(tester, 'Ajouter une photo de la carte d’identité');
      await tester.tap(find.text('Galerie'));
      await tester.pumpAndSettle();
      expect(
        find.text('Pièce d’identité jointe · toucher pour retirer'),
        findsOneWidget,
      );
      await tapText(tester, 'Pièce d’identité jointe · toucher pour retirer');
      expect(
        find.text('Ajouter une photo de la carte d’identité'),
        findsOneWidget,
      );
    });
  });

  group('signatures', () {
    testWidgets(
      'inspecteur : confirmation inactive tant que rien n’est tracé',
      (tester) async {
        await _open(tester);
        await _toSignatures(tester);
        expect(find.text('Signature de l’inspecteur'), findsOneWidget);
        expect(find.text('Document'), findsOneWidget);
        expect(find.text('État des lieux d’entrée INS-000001'), findsOneWidget);
        expect(find.text('Horodatage'), findsOneWidget);
        expect(find.textContaining('21 déc'), findsWidgets);
        await tester.tap(find.text('Confirmer la signature'));
        await tester.pumpAndSettle();
        expect(find.text('Signature de l’inspecteur'), findsOneWidget);
      },
    );

    testWidgets('étape précédente : retour aux informations', (tester) async {
      await _open(tester);
      await _toSignatures(tester);
      await tapText(tester, 'Étape précédente');
      expect(find.text('Informations du client'), findsOneWidget);
    });

    testWidgets('effacer remet le pavé à zéro', (tester) async {
      await _open(tester);
      await _toSignatures(tester);
      await _scribble(tester);
      await tester.tap(find.text('Effacer'));
      await tester.pump();
      final pad = tester.widget<SignaturePad>(find.byType(SignaturePad));
      expect(pad.controller.hasDrawn, isFalse);
    });

    testWidgets('les deux signatures : clôture envoyée au serveur', (
      tester,
    ) async {
      final (app, server) = await _open(tester);
      await _toSignatures(tester);
      await _scribble(tester);
      await _confirm(tester);
      expect(find.text('Signature du client'), findsOneWidget);
      expect(
        find.text('Denise Pichon doit signer dans la zone ci-dessous'),
        findsOneWidget,
      );
      expect(callsOf(app, 'POST'), isEmpty);
      await _scribble(tester);
      await _confirm(tester);
      final post = callsOf(app, 'POST').single;
      expect(post.path.endsWith('/inspections/$entryId/close'), isTrue);
      expect(firstFormField(post, 'lock_version'), '1');
      expect(firstFormField(post, 'signatories[0][capacity]'), 'Agent');
      expect(firstFormField(post, 'signatories[0][outcome]'), 'signed');
      expect(firstFormField(post, 'signatories[0][date]'), '2026-12-21');
      expect(firstFormField(post, 'signatories[1][name]'), 'Denise Pichon');
      expect(firstFormField(post, 'signatories[1][capacity]'), 'Locataire');
      expect(firstFormField(post, 'signatories[1][outcome]'), 'signed');
      expect(firstFormField(post, 'client[first_name]'), 'Denise');
      expect(firstFormField(post, 'client[last_name]'), 'Pichon');
      expect(firstFormField(post, 'client[email]'), 'denise@example.test');
      final file = formFiles(post).singleWhere((f) => f.key == 'file');
      expect(file.value.filename, 'INS-000001.pdf');
      expect(file.value.contentType.toString(), 'application/pdf');
      expect(server.entry, 'inspection_recorded_show');
      expect(find.text('État des lieux enregistré'), findsOneWidget);
      expect(
        find.text('Le rapport PDF a été généré avec les signatures.'),
        findsOneWidget,
      );
    });

    testWidgets('le client refuse : motif exigé puis refus consigné', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await _toSignatures(tester);
      await _scribble(tester);
      await _confirm(tester);
      await tapText(tester, 'Le client refuse de signer');
      expect(find.text('Motif du refus de signer'), findsOneWidget);
      await tester.tap(find.text('Enregistrer le refus'));
      await tester.pumpAndSettle();
      expect(find.text('Saisissez le motif du refus.'), findsOneWidget);
      expect(callsOf(app, 'POST'), isEmpty);
      await tester.enterText(
        find.byType(EditableText).last,
        'Désaccord sur la cuisine',
      );
      await tester.runAsync(() async {
        await tester.tap(find.text('Enregistrer le refus'));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await settleReal(tester);
      final post = callsOf(app, 'POST').single;
      expect(firstFormField(post, 'signatories[1][outcome]'), 'refused');
      expect(
        firstFormField(post, 'signatories[1][refusal_reason]'),
        'Désaccord sur la cuisine',
      );
      expect(find.text('État des lieux enregistré'), findsOneWidget);
    });

    testWidgets('fiche modifiée entre-temps (409) : message, étape conservée', (
      tester,
    ) async {
      final server = InspectionsApi()
        ..entry = 'inspection_in_progress'
        ..script['POST /inspections/$entryId/close'] = [
          apiProblem(
            'agency/inspections/problem_inspection_stale_version',
            status: 409,
          ),
        ];
      await _open(tester, server: server);
      await _toSignatures(tester);
      await _scribble(tester);
      await _confirm(tester);
      await _scribble(tester);
      await _confirm(tester);
      expect(find.text('État des lieux enregistré'), findsNothing);
      expect(find.text('Signature du client'), findsOneWidget);
    });
  });

  group('état enregistré', () {
    testWidgets('signataires, non publié, puis publication', (tester) async {
      final (app, _) = await _open(tester, signed: true);
      for (final text in [
        'État des lieux enregistré',
        'Signataires',
        'Koffi Adjovi · Agent',
        'Célestin Houdo · Locataire',
        'A refusé de signer',
        'Non publié',
        'Le locataire ne voit pas encore le document.',
        'Voir le rapport',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      await tester.tap(find.text('Publier au locataire'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.text('État des lieux publié : le locataire est notifié'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(
        callsOf(
          app,
          'POST',
        ).single.path.endsWith('/inspections/$entryId/publish'),
        isTrue,
      );
      expect(find.text('Publié au locataire'), findsOneWidget);
      expect(find.textContaining('Publié le'), findsOneWidget);
    });

    testWidgets('« Voir le rapport » ouvre le rapport', (tester) async {
      final (app, _) = await _open(tester, signed: true);
      await tester.tap(find.text('Voir le rapport'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(app.router.current.name, reportRoute);
    });
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = InspectionsApi()
      ..entry = 'inspection_in_progress'
      ..script['GET /inspections/$entryId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Informations du client'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('sans débordement à ${width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      await _open(tester, size: Size(width, 2400), textScale: scale);
      expect(tester.takeException(), isNull);
      await _toSignatures(tester);
      expect(tester.takeException(), isNull);
      await _scribble(tester);
      await _confirm(tester);
      expect(tester.takeException(), isNull);
      await _open(
        tester,
        size: Size(width, 2400),
        textScale: scale,
        signed: true,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

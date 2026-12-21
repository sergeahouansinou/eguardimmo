import 'package:eguardimmo/features/agency/inspections/widgets/signature_pad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'inspections_api.dart';
import 'inspections_form_rig.dart';
import 'inspections_harness.dart';

const _label = 'BL-2026-76772 · Édouard Gillet, Léa Gillet';

Future<FormRig> _openCapture(
  WidgetTester tester, {
  Size size = const Size(390, 2600),
  double textScale = 1,
}) async {
  final rig = await pumpForm(tester, size: size, textScale: textScale);
  await tapText(tester, 'Choisir un bail');
  await tester.tap(find.text(_label).last);
  await tester.pumpAndSettle();
  await tapText(tester, 'Saisir sur l’appareil');
  return rig;
}

Future<void> _addWall(WidgetTester tester, {String state = 'Dégradé'}) async {
  await tapText(tester, 'Ajouter un élément');
  await tapText(tester, 'Séjour');
  await tapText(tester, 'Murs');
  await tapText(tester, state);
  await tester.enterText(
    find.widgetWithText(
      TextFormField,
      'Ex. : trace d’humidité en bas à gauche',
    ),
    'Trace d’humidité',
  );
  await tapText(tester, 'Enregistrer l’élément');
}

Future<void> _refuse(WidgetTester tester, String row, {String? name}) async {
  await tapText(tester, row);
  if (name != null) {
    await tester.enterText(find.byType(TextFormField).first, name);
  }
  await tapText(tester, 'Le signataire refuse de signer');
  await tester.enterText(find.byType(TextFormField).last, 'Désaccord');
  await tapText(tester, 'Consigner le refus');
}

void main() {
  testWidgets('démarre avec les locataires du bail comme signataires', (
    tester,
  ) async {
    await _openCapture(tester);
    expect(find.text('Édouard Gillet'), findsOneWidget);
    expect(find.text('Léa Gillet'), findsOneWidget);
    expect(find.text('Nom à saisir'), findsOneWidget);
    expect(find.text('À signer'), findsNWidgets(3));
    expect(find.text('Générer le PDF'), findsOneWidget);
  });

  testWidgets('un élément saisi apparaît sous sa pièce avec son état', (
    tester,
  ) async {
    await _openCapture(tester);
    await _addWall(tester);
    expect(find.text('Séjour'), findsWidgets);
    expect(find.text('Murs'), findsOneWidget);
    expect(find.text('Dégradé'), findsOneWidget);
    expect(find.textContaining('1 élément(s)'), findsOneWidget);
    expect(find.textContaining('1 défaut(s)'), findsOneWidget);
  });

  testWidgets('un élément se corrige puis se retire', (tester) async {
    await _openCapture(tester);
    await _addWall(tester);
    await tapText(tester, 'Murs');
    expect(find.text('Modifier l’élément'), findsOneWidget);
    await tapText(tester, 'Retirer cet élément');
    expect(find.text('Murs'), findsNothing);
    expect(find.textContaining('0 élément(s)'), findsOneWidget);
  });

  testWidgets('générer exige qu’au moins un élément soit saisi', (
    tester,
  ) async {
    await _openCapture(tester);
    final button = find.widgetWithText(FilledButton, 'Générer le PDF');
    expect(
      tester.widgetList<FilledButton>(button).every((b) => b.onPressed == null),
      isTrue,
    );
  });

  testWidgets('un signataire doit signer ou refuser avant la génération', (
    tester,
  ) async {
    await _openCapture(tester);
    await _addWall(tester);
    expect(
      find.textContaining('Chaque signataire doit signer ou refuser'),
      findsOneWidget,
    );
    await tapText(tester, 'Édouard Gillet');
    expect(find.byType(SignaturePad), findsOneWidget);
    await tapText(tester, 'Valider la signature');
    expect(find.textContaining('Faites signer'), findsOneWidget);
  });

  testWidgets(
    'rédiger puis enregistrer : PDF joint, refus non déclarés au serveur',
    (tester) async {
      final rig = await _openCapture(tester);
      await _addWall(tester);
      await _refuse(tester, 'Édouard Gillet');
      await _refuse(tester, 'Léa Gillet');
      await _refuse(tester, 'Nom à saisir', name: 'Agent Immo');
      expect(find.text('A refusé de signer'), findsNWidgets(3));
      await tester.runAsync(() async {
        await tester.tap(find.text('Générer le PDF'));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pumpAndSettle();
      expect(find.text('etat-des-lieux-entry-20261115.pdf'), findsOneWidget);
      await tapText(tester, 'Enregistrer en brouillon');
      final post = rig.api.calls.singleWhere((c) => c.method == 'POST');
      final names = formFields(post).map((f) => f.key).toList();
      expect(names.where((n) => n.startsWith('signatories')), isEmpty);
      expect(firstFormField(post, 'kind'), 'entry');
      expect(rig.viewModel.created, isNotNull);
    },
  );

  testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
    await _openCapture(tester, size: const Size(320, 3200), textScale: 1.6);
    await _addWall(tester);
    expect(tester.takeException(), isNull);
  });
}

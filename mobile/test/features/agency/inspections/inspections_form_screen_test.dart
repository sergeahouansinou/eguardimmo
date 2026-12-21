import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'fake_platform_file.dart';
import 'inspections_api.dart';
import 'inspections_form_rig.dart';
import 'inspections_harness.dart';

const _lease = '01a1ef81-4fb4-70fa-a070-6b296b02b3e9';
const _label = 'BL-2026-76772 · Édouard Gillet, Léa Gillet';

final _pdf = Uint8List.fromList('%PDF-1.7 contenu'.codeUnits);

Future<FakePlatformFile?> _picked() async =>
    FakePlatformFile('edl-sortie.pdf', _pdf);

Future<void> _chooseLease(WidgetTester tester) async {
  await tapText(tester, 'Choisir un bail');
  await tester.tap(find.text(_label).last);
  await tester.pumpAndSettle();
}

List<RecordedCall> _posts(FormRig rig) =>
    rig.api.calls.where((c) => c.method == 'POST').toList();

void main() {
  testWidgets('propose les baux hors brouillons avec une recherche', (
    tester,
  ) async {
    await pumpForm(tester, pick: _picked);
    await tapText(tester, 'Choisir un bail');
    expect(find.text(_label), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'zzz');
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun bail ne correspond à cette recherche.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).last, 'gillet');
    await tester.pumpAndSettle();
    expect(find.text(_label), findsOneWidget);
  });

  testWidgets('le bail du contexte est présélectionné', (tester) async {
    await pumpForm(tester, pick: _picked, leaseId: _lease);
    expect(find.text(_label), findsOneWidget);
    expect(find.text('Choisir un bail'), findsNothing);
  });

  testWidgets('sans bail ni PDF, rien n’est envoyé', (tester) async {
    final rig = await pumpForm(tester, pick: _picked);
    await tapText(tester, 'Enregistrer en brouillon');
    expect(find.text('Choisissez le bail concerné.'), findsOneWidget);
    expect(_posts(rig), isEmpty);
    await _chooseLease(tester);
    await tapText(tester, 'Enregistrer en brouillon');
    expect(find.text('Ajoutez le PDF de l’état des lieux.'), findsOneWidget);
    expect(_posts(rig), isEmpty);
  });

  testWidgets('un fichier qui n’est pas un PDF est refusé', (tester) async {
    await pumpForm(
      tester,
      pick: () async => FakePlatformFile(
        'faux.pdf',
        Uint8List.fromList('GIF89a....'.codeUnits),
      ),
    );
    await tapText(tester, 'Choisir un PDF');
    expect(find.textContaining('pas un PDF'), findsOneWidget);
    expect(find.text('faux.pdf'), findsNothing);
  });

  testWidgets('enregistre un brouillon : multipart, client_id et relecture', (
    tester,
  ) async {
    final rig = await pumpForm(tester, pick: _picked);
    await _chooseLease(tester);
    await tapText(tester, 'Sortie');
    await tapText(tester, 'Choisir un PDF');
    expect(find.text('edl-sortie.pdf'), findsOneWidget);
    await tapText(tester, 'Enregistrer en brouillon');
    final post = _posts(rig).single;
    expect(post.path, endsWith('/leases/$_lease/inspections'));
    expect(firstFormField(post, 'kind'), 'exit');
    expect(firstFormField(post, 'performed_by'), 'agent');
    expect(firstFormField(post, 'performed_on'), '2026-11-15');
    expect(
      RegExp(r'^[0-9a-f-]{36}$')
          .hasMatch('${firstFormField(post, 'client_id')}'),
      isTrue,
    );
    expect(rig.viewModel.created?.id, exitId);
    expect(find.text('route:${RouteName.agencyInspection}'), findsOneWidget);
  });

  testWidgets('un 422 est affiché avec ses champs et rien n’est créé', (
    tester,
  ) async {
    final server = InspectionsApi();
    final rig = await pumpForm(tester, server: server, pick: _picked);
    await _chooseLease(tester);
    await tapText(tester, 'Choisir un PDF');
    server.script['POST /leases/$_lease/inspections'] = [
      apiProblem('agency/inspections/problem_validation_failed', status: 422),
    ];
    await tapText(tester, 'Enregistrer en brouillon');
    expect(find.textContaining('Date'), findsWidgets);
    expect(rig.viewModel.created, isNull);
    expect(_posts(rig), hasLength(1));
  });

  testWidgets('une coupure réseau puis un renvoi gardent le même client_id', (
    tester,
  ) async {
    final server = InspectionsApi();
    final rig = await pumpForm(tester, server: server, pick: _picked);
    await _chooseLease(tester);
    await tapText(tester, 'Choisir un PDF');
    server.script['POST /leases/$_lease/inspections'] = [networkFailure()];
    await tapText(tester, 'Enregistrer en brouillon');
    await tapText(tester, 'Enregistrer en brouillon');
    final ids = [for (final c in _posts(rig)) firstFormField(c, 'client_id')];
    expect(ids, hasLength(2));
    expect(ids.first, ids.last);
  });

  testWidgets('changer le type après la rédaction signale un PDF périmé', (
    tester,
  ) async {
    final rig = await pumpForm(tester, pick: _picked);
    await _chooseLease(tester);
    await tapText(tester, 'Saisir sur l’appareil');
    await tapText(tester, 'Ajouter un élément');
    expect(find.text('Saisie sur l’appareil'), findsWidgets);
    expect(_posts(rig), isEmpty);
  });

  testWidgets('un signataire sans nom bloque l’envoi', (tester) async {
    final rig = await pumpForm(tester, pick: _picked);
    await _chooseLease(tester);
    await tapText(tester, 'Choisir un PDF');
    await tapText(tester, 'Ajouter un signataire');
    await tapText(tester, 'Enregistrer en brouillon');
    expect(find.textContaining('Indiquez le nom'), findsOneWidget);
    expect(_posts(rig), isEmpty);
  });

  testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
    await pumpForm(
      tester,
      pick: _picked,
      size: const Size(320, 3000),
      textScale: 1.6,
    );
    await _chooseLease(tester);
    await tapText(tester, 'Choisir un PDF');
    expect(tester.takeException(), isNull);
    expect(find.byType(AppSheet), findsNothing);
  });
}

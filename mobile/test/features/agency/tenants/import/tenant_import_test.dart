import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/agency_tenant_tools_harness.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/harness.dart';

const _csv =
    'Nom,Prénom,E-mail,Téléphone,Adresse\n'
    'Hernandez,Camille,camille@example.test,+33612345678,\n'
    'Martin,Léa,lea@example.test,,\n'
    'Kadja,Samson,skadja@example.test,,\n';

Finder _dropZone() => find.text('Choisir un fichier XLSX ou CSV');

Finder _fieldWith(String text) =>
    find.byWidgetPredicate((w) => w is TextField && w.controller?.text == text);

Future<(Harness, ToolsApi)> _open(
  WidgetTester tester, {
  List<PickedAttachment> picks = const [],
  ToolsApi? server,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) => openTools(
  tester,
  path: RouteName.agencyTenantImport,
  picks: picks,
  server: server,
  size: size,
  textScale: textScale,
);

List<RecordedCall> _imports(ToolsApi server) => server.imports;

void main() {
  testWidgets('contenu initial : fichier, feuille, colonnes, doublons, note', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Importer des locataires'), findsWidgets);
    expect(_dropZone(), findsOneWidget);
    expect(
      find.text('Depuis le téléphone, Drive ou les e-mails'),
      findsOneWidget,
    );
    expect(find.text('Colonnes du fichier'), findsOneWidget);
    expect(find.text('Autoriser les doublons'), findsOneWidget);
    expect(find.textContaining('Tout ou rien'), findsOneWidget);
    expect(_fieldWith('Locataires'), findsOneWidget);
    expect(_fieldWith('2'), findsOneWidget);
    expect(find.text('Importer'), findsOneWidget);
  });

  testWidgets('sans fichier : message exact, rien n’est envoyé', (
    tester,
  ) async {
    final (_, server) = await _open(tester);
    await tapLabel(tester, 'Importer');
    expect(find.text('Choisissez un fichier XLSX ou CSV.'), findsOneWidget);
    expect(_imports(server), isEmpty);
  });

  testWidgets('import nominal : corps envoyé, résultat et retour à la liste', (
    tester,
  ) async {
    final (_, server) = await _open(
      tester,
      picks: [csvFile(_csv, name: 'locataires-nov-2026.csv')],
    );
    await tester.tap(_dropZone());
    await tester.pumpAndSettle();
    expect(find.text('locataires-nov-2026.csv'), findsOneWidget);
    expect(find.textContaining('3 lignes'), findsOneWidget);
    await tapLabel(tester, 'Importer');
    final post = _imports(server).single;
    expect(post.path, '/org/$agencyOrgId/parties/import');
    final body = post.body! as Map<String, Object?>;
    expect(body['allow_duplicates'], isFalse);
    expect(body['client_id'], isNotEmpty);
    final rows = body['rows']! as List<Object?>;
    expect(rows, hasLength(3));
    expect(find.text('3 locataires importés'), findsOneWidget);
    expect(find.text('Créé'), findsWidgets);
    expect(find.text('Camille Hernandez'), findsOneWidget);
    await tapLabel(tester, 'Voir les locataires');
    expect(topRoute(tester), RouteName.agencyTenantsHome);
  });

  testWidgets('doublons refusés : détail des lignes puis réimport autorisé', (
    tester,
  ) async {
    final server = ToolsApi()
      ..script['POST /parties/import'] = [
        apiProblem(
          'agency/tenant_tools/problem_import_duplicates',
          status: 409,
        ),
      ];
    await _open(tester, picks: [csvFile(_csv)], server: server);
    await tester.tap(_dropZone());
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Importer');
    expect(find.textContaining('doublon possible'), findsWidgets);
    expect(find.textContaining('Aucune fiche n’a été créée.'), findsOneWidget);
    expect(find.text('Modifier l’import'), findsOneWidget);
    await tapLabel(tester, 'Autoriser les doublons et réimporter');
    expect(find.text('3 locataires importés'), findsOneWidget);
    final bodies = [
      for (final call in server.imports) call.body! as Map<String, Object?>,
    ];
    expect(bodies.last['allow_duplicates'], isTrue);
  });

  testWidgets('ligne d’en-tête prise pour une fiche : erreur sans envoi', (
    tester,
  ) async {
    final (_, server) = await _open(tester, picks: [csvFile(_csv)]);
    await tester.tap(_dropZone());
    await tester.pumpAndSettle();
    await tester.enterText(_fieldWith('2').first, '1');
    await tapLabel(tester, 'Importer');
    expect(find.textContaining('ligne invalide'), findsOneWidget);
    expect(find.text('Modifier l’import'), findsOneWidget);
    expect(_imports(server), isEmpty);
    await tapLabel(tester, 'Modifier l’import');
    expect(_dropZone(), findsNothing);
    expect(find.text('Importer'), findsOneWidget);
  });

  testWidgets('numéro de ligne invalide : message exact', (tester) async {
    final (_, server) = await _open(tester, picks: [csvFile(_csv)]);
    await tester.tap(_dropZone());
    await tester.pumpAndSettle();
    await tester.enterText(_fieldWith('2').first, '0');
    await tapLabel(tester, 'Importer');
    expect(
      find.text('Indiquez un numéro de ligne (1 ou plus).'),
      findsOneWidget,
    );
    expect(_imports(server), isEmpty);
  });

  testWidgets('classeur XLSX : feuille reconnue et lignes comptées', (
    tester,
  ) async {
    await _open(
      tester,
      picks: [
        fileFrom(
          'test/fixtures/files/locataires.xlsx',
          mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ),
      ],
    );
    await tester.tap(_dropZone());
    await tester.pumpAndSettle();
    expect(find.text('locataires.xlsx'), findsOneWidget);
    expect(find.textContaining('appuyer pour retirer'), findsOneWidget);
  });

  testWidgets('fichier non lisible : message et aucun envoi', (tester) async {
    final (_, server) = await _open(
      tester,
      picks: [csvFile('', name: 'vide.csv')],
    );
    await tester.tap(_dropZone());
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Importer');
    expect(_imports(server), isEmpty);
    expect(find.text('Choisissez un fichier XLSX ou CSV.'), findsNothing);
  });

  testWidgets('accessible depuis l’action du formulaire de création', (
    tester,
  ) async {
    await openTools(tester, path: RouteName.agencyTenantNew);
    await tester.tap(find.byTooltip('Importer depuis un fichier'));
    await tester.pumpAndSettle();
    expect(topRoute(tester), RouteName.agencyTenantImport);
  });

  for (final (width, scale) in [(320.0, 1.0), (375.0, 1.0), (320.0, 2.0)]) {
    testWidgets('aucun débordement à ${width.toInt()} px, texte x$scale', (
      tester,
    ) async {
      await _open(tester, size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}

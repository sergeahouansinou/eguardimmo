import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'inspections_harness.dart';

const _terrasseId = '01a29dd0-24b4-7335-b3cc-f87827cb03b1';
const _rideauId = '01a29dd0-24b6-73ad-8075-97e86814681e';

Future<(Harness, InspectionsApi)> _open(
  WidgetTester tester, {
  InspectionsApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openInspections(
  tester,
  configRoute,
  server: server,
  size: size,
  textScale: textScale,
);

InspectionsApi _custom() => InspectionsApi()
  ..zones = 'zones_custom'
  ..types = 'types_custom';

Future<void> _openAdd(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajouter'));
  await tester.pumpAndSettle();
}

void main() {
  setUpInspections();

  group('zones', () {
    testWidgets('catalogue de base : étages et mention Système', (
      tester,
    ) async {
      await _open(tester);
      for (final text in [
        'Configuration',
        'Zones / Pièces',
        'Types d’éléments',
        'Les zones proposées à la saisie d’un élément. Les zones système ne se modifient pas.',
        'Entrée',
        'Rez-de-chaussée',
        'Cave',
        'Sous-sol',
        'Chambre 1',
        'Étage 1',
        'Système',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.byTooltip('Ajouter'), findsOneWidget);
      expect(find.byTooltip('Modifier Entrée'), findsNothing);
    });

    testWidgets('zone de l’agence : modifier et supprimer proposés', (
      tester,
    ) async {
      await _open(tester, server: _custom());
      expect(find.text('Terrasse'), findsOneWidget);
      expect(find.byTooltip('Modifier Terrasse'), findsOneWidget);
      expect(find.byTooltip('Supprimer Terrasse'), findsOneWidget);
    });

    testWidgets('créer : nom exigé puis POST avec l’étage et message', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await _openAdd(tester);
      expect(find.text('Nouvelle zone'), findsOneWidget);
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(find.text('Le nom est obligatoire.'), findsOneWidget);
      expect(callsOf(app, 'POST'), isEmpty);
      await tester.enterText(find.byType(EditableText).at(0), 'Terrasse');
      await tester.enterText(find.byType(EditableText).at(1), '1');
      await tester.tap(find.text('Créer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Zone « Terrasse » créée'), findsOneWidget);
      await tester.pumpAndSettle();
      final post = callsOf(app, 'POST').single;
      expect(post.path.endsWith('/inspection-zones'), isTrue);
      expect(post.body, {'name': 'Terrasse', 'floor': 1});
      expect(find.text('Terrasse'), findsOneWidget);
    });

    testWidgets('étage hors limites : refus local, aucune écriture', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await _openAdd(tester);
      await tester.enterText(find.byType(EditableText).at(0), 'Terrasse');
      await tester.enterText(find.byType(EditableText).at(1), '99');
      await tester.tap(find.text('Créer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.text('Étage invalide : un nombre de -5 à 60.'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(callsOf(app, 'POST'), isEmpty);
    });

    testWidgets('modifier : PATCH sur l’entrée, message de modification', (
      tester,
    ) async {
      final (app, _) = await _open(tester, server: _custom());
      await tester.tap(find.byTooltip('Modifier Terrasse'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier la zone'), findsOneWidget);
      final fields = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .map((f) => f.controller.text)
          .toList();
      expect(fields, ['Terrasse', '0']);
      await tester.enterText(
        find.byType(EditableText).at(0),
        'Grande terrasse',
      );
      await tester.enterText(find.byType(EditableText).at(1), '1');
      await tester.tap(find.text('Modifier').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Zone « Grande terrasse » modifiée'), findsOneWidget);
      await tester.pumpAndSettle();
      final patch = callsOf(app, 'PATCH').single;
      expect(patch.path.endsWith('/inspection-zones/$_terrasseId'), isTrue);
      expect(patch.body, {'name': 'Grande terrasse', 'floor': 1});
    });

    testWidgets('supprimer : confirmation, DELETE, message', (tester) async {
      final (app, _) = await _open(tester, server: _custom());
      await tester.tap(find.byTooltip('Supprimer Terrasse'));
      await tester.pumpAndSettle();
      expect(find.text('Attention'), findsOneWidget);
      expect(
        find.text('Voulez-vous vraiment supprimer la zone « Terrasse » ?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Oui, supprimer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Zone supprimée'), findsOneWidget);
      await tester.pumpAndSettle();
      final delete = callsOf(app, 'DELETE').single;
      expect(delete.path.endsWith('/inspection-zones/$_terrasseId'), isTrue);
      expect(find.text('Terrasse'), findsNothing);
    });

    testWidgets('supprimer puis annuler : aucune écriture', (tester) async {
      final (app, _) = await _open(tester, server: _custom());
      await tester.tap(find.byTooltip('Supprimer Terrasse'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(callsOf(app, 'DELETE'), isEmpty);
      expect(find.text('Terrasse'), findsOneWidget);
    });

    testWidgets('serveur : nom déjà pris, message affiché', (tester) async {
      final server = InspectionsApi()
        ..script['POST /inspection-zones'] = [
          apiProblem(
            'agency/inspections/problem_catalog_duplicate',
            status: 422,
          ),
        ];
      await _open(tester, server: server);
      await _openAdd(tester);
      await tester.enterText(find.byType(EditableText).at(0), 'Salon');
      await tester.tap(find.text('Créer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('existe déjà'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('aucune zone : message centré', (tester) async {
      final server = InspectionsApi()
        ..script['GET /inspection-zones'] = [
          {'data': <Object?>[]},
        ];
      await _open(tester, server: server);
      expect(find.text('Aucune zone disponible'), findsOneWidget);
    });
  });

  group('types d’éléments', () {
    Future<void> toTypes(WidgetTester tester) async {
      await tester.tap(find.text('Types d’éléments'));
      await tester.pumpAndSettle();
    }

    testWidgets('liste, intro et entrées de l’agence', (tester) async {
      await _open(tester, server: _custom());
      await toTypes(tester);
      expect(
        find.text(
          'Les types d’éléments proposés à la saisie. Les types système ne se modifient pas.',
        ),
        findsOneWidget,
      );
      expect(find.text('Murs'), findsOneWidget);
      expect(find.text('Type d’élément'), findsWidgets);
      expect(find.text('Rideau'), findsOneWidget);
      expect(find.byTooltip('Modifier Rideau'), findsOneWidget);
      expect(find.byTooltip('Supprimer Rideau'), findsOneWidget);
    });

    testWidgets('créer : sans étage, POST puis message', (tester) async {
      final (app, _) = await _open(tester);
      await toTypes(tester);
      await _openAdd(tester);
      expect(find.text('Nouveau type'), findsOneWidget);
      expect(find.byType(EditableText), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'Rideau');
      await tester.tap(find.text('Créer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Type « Rideau » créé'), findsOneWidget);
      await tester.pumpAndSettle();
      final post = callsOf(app, 'POST').single;
      expect(post.path.endsWith('/inspection-element-types'), isTrue);
      expect(post.body, {'name': 'Rideau'});
    });

    testWidgets('supprimer : message du type', (tester) async {
      final (app, _) = await _open(tester, server: _custom());
      await toTypes(tester);
      await tester.tap(find.byTooltip('Supprimer Rideau'));
      await tester.pumpAndSettle();
      expect(
        find.text('Voulez-vous vraiment supprimer le type « Rideau » ?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Oui, supprimer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Type supprimé'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(
        callsOf(
          app,
          'DELETE',
        ).single.path.endsWith('/inspection-element-types/$_rideauId'),
        isTrue,
      );
    });
  });

  testWidgets('comptable : lecture seule', (tester) async {
    final server = _custom()..roles = 'agency/roles_accountant';
    final (app, _) = await _open(tester, server: server);
    expect(find.text('Terrasse'), findsOneWidget);
    expect(find.byTooltip('Ajouter'), findsNothing);
    expect(find.byTooltip('Modifier Terrasse'), findsNothing);
    expect(find.byTooltip('Supprimer Terrasse'), findsNothing);
    expect(callsOf(app, 'POST'), isEmpty);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = InspectionsApi()
      ..script['GET /inspection-zones'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Rez-de-chaussée'), findsWidgets);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('sans débordement à ${width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      await _open(
        tester,
        server: _custom(),
        size: Size(width, 2400),
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Types d’éléments'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _openAdd(tester);
      expect(tester.takeException(), isNull);
    });
  }
}

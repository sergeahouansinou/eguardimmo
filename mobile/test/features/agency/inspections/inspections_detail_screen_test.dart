import 'dart:ui';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'inspections_harness.dart';

Future<(Harness, InspectionsApi)> _open(
  WidgetTester tester, {
  String id = entryId,
  InspectionsApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openInspections(
  tester,
  detailRoute,
  arguments: ResourceArgs(id),
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> _filter(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Filtrer par statut'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpInspections();

  group('enregistré', () {
    testWidgets('résumé, éléments par pièce, états et relevé', (tester) async {
      await _open(tester);
      for (final text in [
        'Détail de l’état des lieux',
        'Entrée',
        'Enregistré',
        '6 éléments',
        'Résidence Vallee',
        'Denise Pichon',
        'Date de réalisation',
        'Réalisé par',
        'L’agence',
        'Pièces inspectées',
        'Éléments inspectés',
        'Salon',
        'Cuisine',
        'Clé de la boîte aux lettres',
        'Manquant',
        'Relevé : 142,380 m³',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.byTooltip('Ajouter'), findsNothing);
    });

    testWidgets('filtre par état : ne garde que les éléments concernés', (
      tester,
    ) async {
      await _open(tester);
      await _filter(tester, 'Manquant');
      expect(find.text('Clé de la boîte aux lettres'), findsOneWidget);
      expect(find.text('Évier'), findsNothing);
    });

    testWidgets('publier : confirmation, POST, fiche relue', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.text('Publier au locataire'));
      await tester.pumpAndSettle();
      expect(
        find.text('Le locataire sera notifié et pourra ajouter des remarques.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Oui, publier'));
      await tester.pumpAndSettle();
      final post = callsOf(app, 'POST').single;
      expect(post.path.endsWith('/inspections/$entryId/publish'), isTrue);
      expect(
        find.text('État des lieux publié : le locataire est notifié'),
        findsOneWidget,
      );
      expect(find.text('Publié'), findsWidgets);
      expect(find.text('Publier au locataire'), findsNothing);
      expect(find.text('Voir le rapport'), findsOneWidget);
    });

    testWidgets('publier puis annuler : aucune écriture', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.text('Publier au locataire'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(callsOf(app, 'POST'), isEmpty);
    });

    testWidgets('publication refusée (409) : message et fiche relue', (
      tester,
    ) async {
      final server = InspectionsApi();
      server.script['POST /inspections/$entryId/publish'] = [
        problem(
          409,
          'inspection_not_publishable',
          'Cet état des lieux ne peut pas être publié.',
        ),
      ];
      final (app, _) = await _open(tester, server: server);
      app.api.calls.clear();
      await tester.tap(find.text('Publier au locataire'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui, publier'));
      await tester.pumpAndSettle();
      expect(
        find.text('Cet état des lieux ne peut pas être publié.'),
        findsOneWidget,
      );
      expect(
        callsOf(
          app,
          'GET',
        ).where((c) => c.path.endsWith('/inspections/$entryId')),
        isNotEmpty,
      );
    });

    testWidgets('« Voir le rapport » ouvre le rapport', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.byTooltip('Voir le rapport'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, reportRoute);
      expect((app.router.current.arguments! as ResourceArgs).id, entryId);
    });

    testWidgets('toucher le locataire ouvre sa fiche', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.text('Denise Pichon'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyTenant);
    });

    testWidgets('comptable : seulement « Voir le rapport », aucune écriture', (
      tester,
    ) async {
      final server = InspectionsApi()..roles = 'agency/roles_accountant';
      final (app, _) = await _open(tester, server: server);
      expect(find.text('Publier au locataire'), findsNothing);
      expect(find.text('Voir le rapport'), findsOneWidget);
      expect(callsOf(app, 'POST'), isEmpty);
    });
  });

  group('en cours', () {
    InspectionsApi inProgress() =>
        InspectionsApi()..entry = 'inspection_in_progress';

    testWidgets('Ajouter, aperçu et clôture ouvrent les bons écrans', (
      tester,
    ) async {
      final (app, _) = await _open(tester, server: inProgress());
      expect(find.text('En cours'), findsWidgets);
      await tester.tap(find.byTooltip('Ajouter'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, elementRoute);
      app.router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Aperçu du rapport'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(app.router.current.name, reportRoute);
      app.router.pop();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Clôturer et signer'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, signatureRoute);
    });

    testWidgets('comptable : ni Ajouter ni clôture', (tester) async {
      final server = inProgress()..roles = 'agency/roles_accountant';
      await _open(tester, server: server);
      expect(find.byTooltip('Ajouter'), findsNothing);
      expect(find.text('Clôturer et signer'), findsNothing);
    });
  });

  group('sortie sans élément', () {
    testWidgets('message centré, sans cadre', (tester) async {
      await _open(tester, id: draftExitId);
      expect(find.text('Aucun élément dans cette catégorie'), findsOneWidget);
      expect(find.text('Choisissez un autre statut.'), findsOneWidget);
    });
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = InspectionsApi()
      ..script['GET /inspections/$entryId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('INS-000001'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('sans débordement à ${width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      await _open(tester, size: Size(width, 2400), textScale: scale);
      expect(tester.takeException(), isNull);
      final server = InspectionsApi()..entry = 'inspection_in_progress';
      await _open(
        tester,
        server: server,
        size: Size(width, 2400),
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

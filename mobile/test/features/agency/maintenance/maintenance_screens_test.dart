import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/widgets/app_choice_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/maintenance_api.dart';

Future<(Harness, MaintenanceApi)> _open(
  WidgetTester tester,
  String path, {
  Object? arguments,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) async {
  final server = MaintenanceApi();
  final app = await pumpApp(
    tester,
    handler: server.call,
    size: size,
    textScale: textScale,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  RouterManager.go(app.router.navigator!, path, arguments: arguments);
  await tester.pumpAndSettle();
  return (app, server);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('liste : onglets avec compteurs serveur, filtre côté serveur', (
    tester,
  ) async {
    final (app, _) = await _open(
      tester,
      RouteName.agencyInterventions,
      size: const Size(320, 900),
    );
    expect(find.text('Ouvertes (1)'), findsOneWidget);
    expect(find.text('Terminées (1)'), findsOneWidget);
    expect(find.text('Archivées (2)'), findsOneWidget);
    expect(find.text('Urgence'), findsOneWidget);
    expect(find.text('Nouvelle'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _tap(tester, find.text('Terminées (1)'));
    expect(app.api.calls.last.query, containsPair('tab', 'done'));
    await _tap(tester, find.widgetWithText(AppChoiceChip, 'Facturée'));
    expect(app.api.calls.last.query, containsPair('status', 'invoiced'));
  });

  testWidgets('devis : liste puis aperçu et soumission au propriétaire', (
    tester,
  ) async {
    final (app, _) = await _open(tester, RouteName.agencyQuotes);
    expect(find.text('[TEST] Plomberie D'), findsOneWidget);
    expect(find.text('Reçu'), findsOneWidget);
    await _tap(tester, find.text('[TEST] Plomberie D'));
    expect(app.router.current.name, RouteName.agencyQuoteSubmission);
    expect(find.text('Joint'), findsOneWidget);
    expect(find.textContaining('Sous le plafond'), findsNothing);
    await _tap(tester, find.text('Soumettre au propriétaire'));
    final post = app.api.calls.singleWhere((c) => c.method == 'POST');
    expect(post.path, endsWith('/submit'));
    expect(find.text('Devis soumis au propriétaire.'), findsOneWidget);
  });

  testWidgets('urgence : motif obligatoire, puis quatre étapes réussies', (
    tester,
  ) async {
    final (app, _) = await _open(tester, RouteName.agencyEmergency);
    await _tap(tester, find.text('Engager l’urgence'));
    expect(
      find.textContaining('Motif : 3 caractères minimum.'),
      findsOneWidget,
    );
    expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);

    await _tap(tester, find.text('Choisir un lot'));
    await _tap(tester, find.text('Résidence Le Roux · LOT-49335'));
    await _tap(tester, find.text('Plomberie'));
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Ex. : Dégât des eaux dans la cage d’escalier',
      ),
      'Dégât des eaux',
    );
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Ex. : l’eau traverse le plafond du 2e étage',
      ),
      'Plafond qui coule',
    );
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Ex. : risque de court-circuit, coupure impossible',
      ),
      'Risque électrique',
    );
    await _tap(tester, find.text('[TEST] Plomberie D'));
    await _tap(tester, find.text('Engager l’urgence'));
    expect(find.text('Urgence engagée'), findsOneWidget);
    expect(
      [
        for (final call in app.api.calls)
          if (call.method == 'POST') call.path.split('/').last,
      ],
      ['interventions', 'qualify', 'assign', 'engage'],
    );
    expect(find.text('Ouvrir la fiche de l’intervention'), findsOneWidget);
  });
}

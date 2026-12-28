import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../money/select_helper.dart';
import 'campaigns_backend.dart';
import 'campaigns_harness.dart';

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('la liste montre diffusions, compteurs et chiffres clés', (
    tester,
  ) async {
    final backend = CampaignsBackend();
    final harness = await pumpCampaigns(tester, handler: backend.handle);
    expect(find.text('Coupure d\'eau mardi'), findsOneWidget);
    expect(find.text('Vœux de fin d\'année'), findsOneWidget);
    expect(find.text('Tous les locataires · 42 destinataires'), findsOneWidget);
    expect(find.text('Brouillon'), findsOneWidget);
    expect(find.text('Programmée'), findsOneWidget);
    expect(find.text('Envoyée'), findsOneWidget);
    expect(find.text('Toutes · 12'), findsOneWidget);
    expect(find.text('50 %'), findsOneWidget);
    expect(find.text('420'), findsOneWidget);
    expect(find.text('Nouvelle diffusion'), findsOneWidget);
    final list = harness.api.calls.firstWhere((c) => c.path == campaignsPath);
    expect(list.query, {'per_page': 25});
    await openSelector(tester, 'Statut');
    expect(find.text('Brouillons · 2'), findsOneWidget);
    expect(find.text('Envoyées · 8'), findsOneWidget);
  });

  testWidgets('un filtre de statut relance la requête et change la liste', (
    tester,
  ) async {
    final backend = CampaignsBackend();
    final harness = await pumpCampaigns(tester, handler: backend.handle);
    await choose(tester, 'Statut', 'Brouillons · 2');
    final filtered = harness.api.calls.lastWhere(
      (c) => c.path == campaignsPath,
    );
    expect(filtered.query, {'per_page': 25, 'status': 'draft'});
    expect(find.text('Coupure d\'eau mardi'), findsOneWidget);
    expect(find.text('Vœux de fin d\'année'), findsNothing);
  });

  testWidgets('la suite se charge par curseur', (tester) async {
    final backend = CampaignsBackend();
    final harness = await pumpCampaigns(tester, handler: backend.handle);
    await _scrollTo(tester, find.text('Afficher plus'));
    await tester.tap(find.text('Afficher plus'));
    await tester.pumpAndSettle();
    final next = harness.api.calls.lastWhere((c) => c.path == campaignsPath);
    expect(next.query, {'per_page': 25, 'cursor': 'eyJpZCI6Mn0'});
    expect(find.text('Rappel du règlement intérieur'), findsOneWidget);
    expect(find.text('Coupure d\'eau mardi'), findsOneWidget);
    expect(find.text('Afficher plus'), findsNothing);
  });

  testWidgets('une ligne ouvre le détail de la diffusion', (tester) async {
    final backend = CampaignsBackend();
    final harness = await pumpCampaigns(tester, handler: backend.handle);
    await tester.tap(find.text('Vœux de fin d\'année'));
    await tester.pumpAndSettle();
    expect(harness.router.current.name, RouteName.agencyCampaign);
    expect(find.text('Annuler la programmation'), findsOneWidget);
  });

  testWidgets('sans diffusion, un état vide invite à en créer une', (
    tester,
  ) async {
    final backend = CampaignsBackend()..listFixture = 'campaigns/list_empty';
    await pumpCampaigns(tester, handler: backend.handle);
    expect(find.text('Aucune diffusion'), findsOneWidget);
    expect(find.text('Nouvelle diffusion'), findsOneWidget);
  });

  testWidgets('une panne serveur s’affiche puis se reprend', (tester) async {
    final backend = CampaignsBackend();
    var failures = 1;
    await pumpCampaigns(
      tester,
      handler: (call) {
        if (call.path == campaignsPath && failures > 0) {
          failures -= 1;
          return problem(
            500,
            'server_error',
            'Le service est momentanément indisponible. Réessayez dans un instant.',
          );
        }
        return backend.handle(call);
      },
    );
    expect(find.textContaining('momentanément indisponible'), findsOneWidget);
    expect(find.text('Nouvelle diffusion'), findsNothing);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Coupure d\'eau mardi'), findsOneWidget);
  });

  testWidgets('un comptable voit un accès réservé, sans bouton de création', (
    tester,
  ) async {
    final backend = CampaignsBackend(role: 'accountant');
    await pumpCampaigns(tester, handler: backend.handle);
    expect(find.text('Accès réservé'), findsOneWidget);
    expect(
      find.textContaining('Votre rôle ne permet pas de les consulter'),
      findsOneWidget,
    );
    expect(find.text('Nouvelle diffusion'), findsNothing);
    expect(find.text('Réessayer'), findsNothing);
  });

  testWidgets('à 320 px la liste ne déborde pas', (tester) async {
    final backend = CampaignsBackend();
    await pumpCampaigns(
      tester,
      handler: backend.handle,
      size: const Size(320, 640),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
    final button = find.widgetWithText(FilledButton, 'Nouvelle diffusion');
    expect(tester.getSize(button).height, lessThanOrEqualTo(40));
  });
}

import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/ownerfunds_route_names.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import 'owner_funds_fixtures.dart';
import 'owner_funds_harness.dart';

List<RecordedCall> _posts(FakeApiClient api) =>
    api.calls.where((c) => c.method == 'POST').toList();

void main() {
  testWidgets(
    'reversements à reverser : mandants, blocage et footer à 320 px',
    (tester) async {
      await openScreen(tester, MoneyRoutes.payouts);
      expect(tester.takeException(), isNull);
      expect(find.text('Claire Martin'), findsWidgets);
      expect(find.text('Paul Durand'), findsWidgets);
      expect(find.text('Retenue active'), findsWidgets);
      expect(find.text('Préparer le lot (1)'), findsOneWidget);
    },
  );

  testWidgets('reversements : texte agrandi sans débordement', (tester) async {
    await openScreen(tester, MoneyRoutes.payouts, textScale: 1.6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rôle sans préparation : pas de bouton de lot', (tester) async {
    final server = OwnerFundsApi()
      ..roles = rolesJson(funds: 'read', sensitive: 'none');
    await openScreen(tester, MoneyRoutes.payouts, server: server);
    expect(find.textContaining('Préparer le lot'), findsNothing);
  });

  testWidgets('préparer le lot : confirmation, écriture puis fiche du lot', (
    tester,
  ) async {
    final server = OwnerFundsApi()..onWrite = (call) => {'data': batchJson()};
    final opened = await openScreen(
      tester,
      MoneyRoutes.payouts,
      server: server,
    );
    await tester.tap(find.text('Préparer le lot (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Un brouillon est créé'), findsOneWidget);
    expect(_posts(opened.api), isEmpty);
    await tester.tap(find.text('Préparer le lot').last);
    await tester.pumpAndSettle();
    final post = _posts(opened.api).single;
    expect(post.path, '$fundsBase/batches');
    expect(post.body, {
      'mandant_ids': [mandantId],
    });
    expect(find.text('RV-2026-0012'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onglet Lots puis Reversés', (tester) async {
    await openScreen(tester, MoneyRoutes.payouts);
    await tester.tap(find.text('Lots'));
    await tester.pumpAndSettle();
    expect(find.text('RV-2026-0012'), findsOneWidget);
    await tester.tap(find.text('Reversés'));
    await tester.pumpAndSettle();
    expect(find.text('Claire Martin'), findsOneWidget);
    expect(find.textContaining('RV-2026-0011'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'lots en panne : échec affiché avec reprise, jamais une liste vide',
    (tester) async {
      final server = OwnerFundsApi()..failing.add('/owner-funds/batches');
      await openScreen(tester, MoneyRoutes.payouts, server: server);
      await tester.tap(find.text('Lots'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Aucun lot de reversements'), findsNothing);
      expect(find.text('Réessayer'), findsOneWidget);
      server.failing.clear();
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('RV-2026-0012'), findsOneWidget);
    },
  );

  testWidgets('fiche du lot brouillon : lignes, contrôles et validation', (
    tester,
  ) async {
    final server = OwnerFundsApi()
      ..onWrite = (call) => {'data': batchJson(status: 'validated')};
    final opened = await openScreen(
      tester,
      OwnerFundsRoutes.batch,
      arguments: const ResourceArgs(batchId),
      server: server,
    );
    expect(find.text('Claire Martin'), findsWidgets);
    expect(find.text('Comptes bancaires valides'), findsOneWidget);
    expect(find.text('Valider le lot'), findsOneWidget);
    await tester.tap(find.text('Valider le lot'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ne se modifie plus'), findsOneWidget);
    await tester.tap(find.text('Valider le lot').last);
    await tester.pumpAndSettle();
    final post = _posts(opened.api).single;
    expect(post.path, '$fundsBase/batches/$batchId/validate');
    expect(post.body, {'lock_version': 3});
    expect(tester.takeException(), isNull);
  });

  testWidgets('fiche du lot : gestionnaire sans validation', (tester) async {
    final server = OwnerFundsApi()
      ..roles = rolesJson(funds: 'prepare', sensitive: 'none');
    await openScreen(
      tester,
      OwnerFundsRoutes.batch,
      arguments: const ResourceArgs(batchId),
      server: server,
    );
    expect(find.text('Valider le lot'), findsNothing);
    expect(find.textContaining('Lecture seule'), findsOneWidget);
  });

  testWidgets('ligne exclue à la main : réinclusion proposée', (tester) async {
    final server = OwnerFundsApi()..onWrite = (call) => {'data': batchJson()};
    final opened = await openScreen(
      tester,
      OwnerFundsRoutes.batch,
      arguments: const ResourceArgs(batchId),
      server: server,
    );
    await tester.tap(find.text('Exclu').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inclure dans le lot'));
    await tester.pumpAndSettle();
    expect(
      _posts(opened.api).single.path,
      '$fundsBase/batches/$batchId/items/$otherItemId/include',
    );
  });

  testWidgets('lot validé : export CSV partagé, virement à exécuter', (
    tester,
  ) async {
    final server = OwnerFundsApi()
      ..batch = batchJson(
        status: 'validated',
        items: [itemJson(status: 'pending')],
      );
    final opened = await openScreen(
      tester,
      OwnerFundsRoutes.batch,
      arguments: const ResourceArgs(batchId),
      server: server,
    );
    expect(find.text('Valider le lot'), findsNothing);
    await tester.tap(find.text('Exporter le lot (CSV)'));
    await tester.pumpAndSettle();
    expect(opened.sharer.shared.single.fileName, 'RV-2026-0012.csv');
    await tester.tap(find.text('Virement à exécuter').first);
    await tester.pumpAndSettle();
    expect(find.text('Déclarer le virement exécuté'), findsOneWidget);
    expect(find.text('Déclarer un échec de virement'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('exécution : rappel du montant et du destinataire', (
    tester,
  ) async {
    final server = OwnerFundsApi()
      ..batch = batchJson(
        status: 'validated',
        items: [itemJson(status: 'pending')],
      )
      ..onWrite = (call) => {'data': itemJson(status: 'paid')};
    final opened = await openScreen(
      tester,
      OwnerFundsRoutes.batch,
      arguments: const ResourceArgs(batchId),
      server: server,
    );
    await tester.tap(find.text('Virement à exécuter').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Déclarer le virement exécuté'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('à Claire Martin'), findsOneWidget);
    expect(find.textContaining('4821'), findsWidgets);
    await tester.tap(find.text('Confirmer le virement'));
    await tester.pumpAndSettle();
    final post = _posts(opened.api).single;
    expect(post.path, endsWith('/items/$itemId/execute'));
    expect(post.headers!['Idempotency-Key'], isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compte du mandant : calcul, retenue et compte rendu', (
    tester,
  ) async {
    await openScreen(
      tester,
      OwnerFundsRoutes.mandant,
      arguments: const ResourceArgs(mandantId),
    );
    expect(find.text('Claire Martin'), findsWidgets);
    expect(find.text('Calcul du mois'), findsOneWidget);
    expect(find.text('Voir le compte rendu de gestion'), findsOneWidget);
    expect(find.text('Poser une retenue'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

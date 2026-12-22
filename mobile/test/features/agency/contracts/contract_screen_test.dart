import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/contracts/contracts_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../suppliers/suppliers_harness.dart';

Future<(Harness, SuppliersApi)> _open(
  WidgetTester tester, {
  String id = draftContractId,
  SuppliersApi? server,
  Size size = const Size(390, 2600),
  double textScale = 1,
}) => openSuppliers(
  tester,
  ContractRoutes.detail,
  arguments: args(id),
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  testWidgets('brouillon : fiche complète et dock activer / supprimer', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Contrat',
      'Contrôle électrique des parties communes',
      'Référence CT-2027-001',
      'Brouillon',
      'Annuel',
      'Renouvellement auto',
      'Élec Services 94',
      'Montant',
      'par an',
      'Période',
      '01 janv. 2027',
      'Indéterminée',
      '30 jours',
      'Détails',
      'Sophie Renard',
      'Résidence Voisin',
      'Awa Diallo',
      'controle-electrique-2027.pdf',
      'Fichier joint · 95 o',
      'Description',
      'Contrôle annuel des installations.',
      'Activer le contrat',
      'Supprimer le contrat',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.textContaining('640,00'), findsOneWidget);
    expect(find.text('Résilier le contrat'), findsNothing);
  });

  testWidgets('activer : POST /activate puis dock de résiliation', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Activer le contrat'));
    final post = writes(app).single;
    expect(post.method, 'POST');
    expect(
      post.path,
      endsWith('/supplier-contracts/$draftContractId/activate'),
    );
    expect(find.text('Contrat activé'), findsOneWidget);
    expect(find.text('Résilier le contrat'), findsOneWidget);
    expect(find.text('Supprimer le contrat'), findsNothing);
  });

  testWidgets('supprimer : confirmation, DELETE, écran « Contrat supprimé »', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Supprimer le contrat'));
    expect(find.text('Supprimer ce contrat ?'), findsOneWidget);
    expect(find.text('Cette action est irréversible.'), findsOneWidget);
    await tapAt(tester, find.text('Oui, supprimer'));
    final call = writes(app).single;
    expect(call.method, 'DELETE');
    expect(call.path, endsWith('/supplier-contracts/$draftContractId'));
    expect(find.text('Contrat supprimé'), findsWidgets);
    expect(find.text('Ce brouillon n’existe plus.'), findsOneWidget);
    expect(find.text('Activer le contrat'), findsNothing);
    await tapAt(tester, find.text('Retour aux contrats'));
    expect(find.text('Ce brouillon n’existe plus.'), findsNothing);
  });

  testWidgets('contrat actif : résilier avec confirmation', (tester) async {
    final (app, _) = await _open(tester, id: activeContractId);
    expect(find.text('Résilier le contrat'), findsOneWidget);
    await tapAt(tester, find.text('Résilier le contrat'));
    expect(find.text('Résilier ce contrat ?'), findsOneWidget);
    expect(find.text('Cette action changera son statut.'), findsOneWidget);
    await tapAt(tester, find.text('Oui, résilier'));
    final post = writes(app).single;
    expect(
      post.path,
      endsWith('/supplier-contracts/$activeContractId/terminate'),
    );
    expect(find.text('Contrat résilié'), findsOneWidget);
    expect(find.text('Résilier le contrat'), findsNothing);
  });

  testWidgets('annuler la confirmation : aucune écriture', (tester) async {
    final (app, _) = await _open(tester, id: activeContractId);
    await tapAt(tester, find.text('Résilier le contrat'));
    await tapAt(tester, find.text('Annuler'));
    expect(writes(app), isEmpty);
  });

  testWidgets('contrat résilié : pas de dock ni de modification', (
    tester,
  ) async {
    final server = SuppliersApi()
      ..contractDetail = apiFixture('agency/contracts/contract_terminated');
    await _open(tester, id: activeContractId, server: server);
    expect(find.text('Résilié'), findsWidgets);
    expect(find.text('Résilier le contrat'), findsNothing);
    expect(find.text('Activer le contrat'), findsNothing);
    expect(find.byTooltip('Modifier le contrat'), findsNothing);
  });

  testWidgets('refus du serveur : message du serveur', (tester) async {
    final server = SuppliersApi()
      ..script['POST /supplier-contracts/$draftContractId/activate'] = [
        problem(
          409,
          'supplier_contract_status_invalid',
          'Ce contrat ne peut pas être activé.',
        ),
        apiFixture('agency/contracts/contract_detail_draft'),
      ];
    await _open(tester, server: server);
    await tapAt(tester, find.text('Activer le contrat'));
    expect(find.text('Ce contrat ne peut pas être activé.'), findsOneWidget);
    expect(find.text('Contrat activé'), findsNothing);
  });

  testWidgets('rôle sans droit : aucun dock ni crayon', (tester) async {
    await _open(
      tester,
      server: SuppliersApi()..roles = 'agency/roles_accountant',
    );
    expect(find.text('Activer le contrat'), findsNothing);
    expect(find.byTooltip('Modifier le contrat'), findsNothing);
  });

  testWidgets('lien fournisseur : ouvre la fiche du fournisseur', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Élec Services 94'));
    expect(app.router.current.name, RouteName.agencySupplier);
  });

  testWidgets('crayon : formulaire de modification', (tester) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Modifier le contrat'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, ContractRoutes.form);
    expect(find.text('Modifier le contrat'), findsOneWidget);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = SuppliersApi()
      ..script['GET /supplier-contracts/$draftContractId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Référence CT-2027-001'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(375, 2600), 1.0),
    (const Size(320, 2600), 1.0),
    (const Size(320, 2600), 2.0),
  ]) {
    testWidgets('sans débordement à ${size.width.toInt()} x$scale', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}

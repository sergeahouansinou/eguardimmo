import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/contracts/contracts_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'suppliers_harness.dart';

Future<(Harness, SuppliersApi)> _open(
  WidgetTester tester, {
  SuppliersApi? server,
  Size size = const Size(390, 2600),
  double textScale = 1,
}) => openSuppliers(
  tester,
  RouteName.agencySupplier,
  arguments: args(supplierId),
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  testWidgets('fiche complète : coordonnées, conditions, activité, contrats', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Fournisseur',
      'Plomberie Marne & Fils',
      'Société · Champs-sur-Marne',
      'Actif',
      'Préféré',
      'Contact',
      '+22997000011',
      'contact@plomberie-mobile.test',
      'SIRET',
      'Conditions',
      '30 jours',
      'Référencé le',
      'Intervient sous 24 h pour les fuites.',
      'Interventions confiées',
      'Factures fournisseur',
      'Contrats (2)',
      'Astreinte plomberie',
      'Remplacement des serrures',
      'Statut du fournisseur',
      'Suspendre',
      'Archiver ce fournisseur',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.byTooltip('Nouveau contrat'), findsOneWidget);
    expect(find.text('Réactiver'), findsNothing);
  });

  testWidgets('suspendre : confirmation, POST, toast', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Suspendre'));
    expect(find.text('Suspendre ce fournisseur ?'), findsOneWidget);
    app.api.calls.clear();
    await tapAt(tester, find.text('Oui, suspendre'));
    final post = writes(app).single;
    expect(post.method, 'POST');
    expect(post.path, endsWith('/suppliers/$supplierId/suspend'));
    expect(find.text('Fournisseur suspendu'), findsOneWidget);
    expect(find.text('Réactiver'), findsOneWidget);
  });

  testWidgets('archiver : POST archive et plus de dock', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Archiver ce fournisseur'));
    expect(find.text('Archiver ce fournisseur ?'), findsOneWidget);
    await tapAt(tester, find.text('Oui, archiver'));
    expect(writes(app).single.path, endsWith('/suppliers/$supplierId/archive'));
    expect(find.text('Fournisseur archivé'), findsOneWidget);
    expect(find.text('Archiver ce fournisseur'), findsNothing);
    expect(find.text('Suspendre'), findsNothing);
  });

  testWidgets('fournisseur suspendu : réactiver', (tester) async {
    final server = SuppliersApi()
      ..supplierDetail = apiFixture('agency/suppliers/supplier_suspended');
    final (app, _) = await _open(tester, server: server);
    expect(find.text('Réactiver'), findsOneWidget);
    expect(find.text('Suspendre'), findsNothing);
    await tapAt(tester, find.text('Réactiver'));
    await tapAt(tester, find.text('Oui, réactiver'));
    expect(
      writes(app).single.path,
      endsWith('/suppliers/$supplierId/activate'),
    );
    expect(find.text('Fournisseur réactivé'), findsOneWidget);
  });

  testWidgets('annuler la confirmation : aucune écriture', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Suspendre'));
    await tapAt(tester, find.text('Annuler'));
    expect(writes(app), isEmpty);
  });

  testWidgets('refus du serveur : message du serveur en rouge', (tester) async {
    final server = SuppliersApi()
      ..script['POST /suppliers/$supplierId/suspend'] = [
        problem(409, 'supplier_status_invalid', 'État incompatible.'),
      ];
    await _open(tester, server: server);
    await tapAt(tester, find.text('Suspendre'));
    await tapAt(tester, find.text('Oui, suspendre'));
    expect(find.text('État incompatible.'), findsOneWidget);
    expect(find.text('Fournisseur suspendu'), findsNothing);
  });

  testWidgets('fournisseur archivé : aucun dock', (tester) async {
    final server = SuppliersApi()
      ..supplierDetail = apiFixture('agency/suppliers/supplier_archived');
    await _open(tester, server: server);
    expect(find.text('Réactiver'), findsNothing);
    expect(find.text('Suspendre'), findsNothing);
    expect(find.text('Archiver ce fournisseur'), findsNothing);
  });

  testWidgets('rôle sans droit : ni dock ni modification', (tester) async {
    await _open(
      tester,
      server: SuppliersApi()..roles = 'agency/roles_accountant',
    );
    expect(find.text('Suspendre'), findsNothing);
    expect(find.byTooltip('Modifier le fournisseur'), findsNothing);
    expect(find.byTooltip('Nouveau contrat'), findsNothing);
  });

  testWidgets('Nouveau contrat : ouvre le formulaire du fournisseur', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.byTooltip('Nouveau contrat'));
    expect(app.router.current.name, ContractRoutes.form);
    expect(find.text('Plomberie Marne & Fils'), findsWidgets);
  });

  testWidgets('toucher un contrat ouvre sa fiche', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Astreinte plomberie'));
    expect(app.router.current.name, ContractRoutes.detail);
  });

  testWidgets('crayon : formulaire de modification', (tester) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Modifier le fournisseur'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencySupplierForm);
    expect(find.text('Enregistrer'), findsOneWidget);
  });

  testWidgets('annuaire illisible : la fiche reste affichée avec le message', (
    tester,
  ) async {
    final server = SuppliersApi()
      ..script['GET /parties/$supplierPartyId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Plomberie Marne & Fils'), findsWidgets);
    expect(
      find.text('Connexion impossible. Vérifiez votre réseau et réessayez.'),
      findsOneWidget,
    );
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = SuppliersApi()
      ..script['GET /suppliers/$supplierId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Plomberie Marne & Fils'), findsWidgets);
  });

  for (final (size, scale) in [
    (const Size(375, 800), 1.0),
    (const Size(320, 800), 1.0),
    (const Size(320, 800), 2.0),
  ]) {
    testWidgets('sans débordement à ${size.width.toInt()} x$scale', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}

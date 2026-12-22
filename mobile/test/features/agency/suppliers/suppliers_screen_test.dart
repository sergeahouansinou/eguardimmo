import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/contracts/contracts_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'suppliers_harness.dart';

Future<(Harness, SuppliersApi)> _open(
  WidgetTester tester, {
  SuppliersApi? server,
  Size size = const Size(390, 2000),
  double textScale = 1,
}) => openSuppliers(
  tester,
  RouteName.agencySuppliers,
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  testWidgets('fournisseurs : lignes, badges, métiers et paiement', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Fournisseurs et contrats',
      'Plomberie Marne & Fils',
      'Élec Services 94',
      'Humidex Assèchement',
      'Société · Champs-sur-Marne',
      'Plomberie',
      'Électricité · Plomberie',
      'Préféré',
      '2 contrats',
      '1 contrat',
      'Aucun contrat',
      'Paiement à 30 j',
      'Paiement comptant',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.text('01 45 94 12 30'), findsOneWidget);
  });

  testWidgets('recherche : filtre les fournisseurs et message sans résultat', (
    tester,
  ) async {
    await _open(tester);
    await tester.enterText(
      find.bySemanticsLabel('Rechercher un fournisseur'),
      'élec',
    );
    await tester.pumpAndSettle();
    expect(find.text('Élec Services 94'), findsOneWidget);
    expect(find.text('Humidex Assèchement'), findsNothing);
    await tester.enterText(
      find.bySemanticsLabel('Rechercher un fournisseur'),
      'zzz',
    );
    await tester.pumpAndSettle();
    expect(find.text('Aucun fournisseur trouvé'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou le filtre de statut.'),
      findsOneWidget,
    );
  });

  testWidgets('filtre de statut : Suspendus sans résultat', (tester) async {
    await _open(tester);
    await tapAt(tester, find.text('Tous').first);
    await tapAt(tester, find.text('Suspendus'));
    expect(find.text('Aucun fournisseur trouvé'), findsOneWidget);
  });

  testWidgets('onglet Contrats : lignes, périodes, bien et auto', (
    tester,
  ) async {
    await _open(tester);
    await tapAt(tester, find.text('Contrats'));
    for (final text in [
      'Astreinte plomberie',
      'Contrôle électrique des parties communes',
      'Brouillon',
      'Actif',
      'Résilié',
      'Mensuel',
      'Annuel',
      'Ponctuel',
      'Auto',
      'Contrat général',
      'Résidence Voisin',
      '01 juil. 2026 - 31 déc. 2026',
      '01 janv. 2027 - Indéterminée',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.text('Rechercher un contrat'), findsNothing);
  });

  testWidgets('onglet Contrats : filtre Actifs et vide', (tester) async {
    await _open(tester);
    await tapAt(tester, find.text('Contrats'));
    await tapAt(tester, find.text('Tous').first);
    await tapAt(tester, find.text('Renouvelés'));
    expect(find.text('Aucun contrat trouvé'), findsOneWidget);
  });

  testWidgets('onglet Stats : chiffres calculés sur les listes', (
    tester,
  ) async {
    await _open(tester);
    await tapAt(tester, find.text('Stats'));
    for (final text in [
      'Fournisseurs actifs',
      'Contrats actifs',
      'Expirent bientôt',
      'Fournisseurs préférés',
      'Montant des contrats actifs',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('3'), findsOneWidget);
    expect(find.textContaining('220,00'), findsOneWidget);
  });

  testWidgets('« + » : feuille Créer puis formulaire de fournisseur', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Créer'));
    await tester.pumpAndSettle();
    expect(find.text('Nouveau fournisseur'), findsOneWidget);
    expect(find.text('Nouveau contrat'), findsOneWidget);
    await tester.tap(find.text('Nouveau fournisseur'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencySupplierForm);
  });

  testWidgets('« + » : nouveau contrat ouvre le formulaire de contrat', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Créer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nouveau contrat'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, ContractRoutes.form);
  });

  testWidgets('toucher un fournisseur ou un contrat ouvre sa fiche', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Plomberie Marne & Fils'));
    expect(app.router.current.name, RouteName.agencySupplier);
    app.router.navigator!.pop();
    await tester.pumpAndSettle();
    await tapAt(tester, find.text('Contrats'));
    await tapAt(tester, find.text('Astreinte plomberie'));
    expect(app.router.current.name, ContractRoutes.detail);
  });

  testWidgets('rôle sans droit d’écriture : pas de « + »', (tester) async {
    await _open(
      tester,
      server: SuppliersApi()..roles = 'agency/roles_accountant',
    );
    expect(find.byTooltip('Créer'), findsNothing);
    expect(find.text('Plomberie Marne & Fils'), findsOneWidget);
  });

  testWidgets('liste vide : message centré sans cadre', (tester) async {
    await _open(
      tester,
      server: SuppliersApi()..suppliers = emptyList('suppliers/suppliers'),
    );
    expect(find.text('Aucun fournisseur trouvé'), findsOneWidget);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = SuppliersApi()
      ..script['GET /suppliers'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Plomberie Marne & Fils'), findsOneWidget);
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
      expect(tester.takeException(), isNull, reason: 'fournisseurs');
      await tapAt(tester, find.text('Contrats'));
      expect(tester.takeException(), isNull, reason: 'contrats');
      await tapAt(tester, find.text('Stats'));
      expect(tester.takeException(), isNull, reason: 'stats');
    });
  }
}

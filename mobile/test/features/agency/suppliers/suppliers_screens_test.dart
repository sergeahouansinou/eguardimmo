import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'suppliers_api.dart';
import 'suppliers_harness.dart';

void main() {
  group('annuaire', () {
    testWidgets('liste : noms, métiers et statuts, sans débordement à 320', (
      tester,
    ) async {
      await openSuppliers(
        tester,
        RouteName.agencySuppliers,
        size: const Size(320, 1200),
        textScale: 1.4,
      );
      expect(find.text('[TEST] Plomberie Mobile'), findsOneWidget);
      expect(find.text('[TEST] Plomberie D'), findsOneWidget);
      expect(find.text('Archivé'), findsWidgets);
      expect(find.text('Nouveau'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ligne cliquable : ouvre la fiche du profil', (tester) async {
      final (app, _) = await openSuppliers(tester, RouteName.agencySuppliers);
      await tapText(tester, '[TEST] Plomberie Mobile');
      expect(
        app.router.current,
        const AppLocation(RouteName.agencySupplier, ResourceArgs(profileId)),
      );
      expect(find.text('Infos'), findsOneWidget);
    });

    testWidgets('statut : le filtre est envoyé au serveur', (tester) async {
      final (app, _) = await openSuppliers(tester, RouteName.agencySuppliers);
      await tapText(tester, 'Suspendus');
      final lists = app.api.calls.where(
        (call) => call.path == '$orgPrefix/suppliers',
      );
      expect(lists.last.query?['status'], 'suspended');
    });

    testWidgets('métier : filtre côté client, sans nouvelle requête', (
      tester,
    ) async {
      final (app, _) = await openSuppliers(tester, RouteName.agencySuppliers);
      final before = app.api.calls.length;
      await tapText(tester, 'Plomberie');
      expect(find.text('[TEST] Plomberie Mobile'), findsOneWidget);
      expect(find.text('[TEST] Plomberie D'), findsNothing);
      expect(
        app.api.calls.skip(before).where((c) => c.path.endsWith('/suppliers')),
        isEmpty,
      );
    });

    testWidgets('liste vide : message centré', (tester) async {
      final server = SuppliersApi()
        ..list = apiFixture('agency/suppliers/suppliers_suspended_empty');
      await openSuppliers(tester, RouteName.agencySuppliers, server: server);
      expect(find.text('Aucun prestataire enregistré.'), findsOneWidget);
    });

    testWidgets('erreur serveur : « Réessayer » recharge la liste', (
      tester,
    ) async {
      final server = SuppliersApi()
        ..failures['GET /suppliers'] = [
          const ApiException(
            statusCode: 500,
            code: 'server_error',
            message: 'Le serveur ne répond pas.',
          ),
        ];
      await openSuppliers(tester, RouteName.agencySuppliers, server: server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapText(tester, 'Réessayer');
      expect(find.text('[TEST] Plomberie D'), findsOneWidget);
    });

    testWidgets('lecture seule : pas de bouton de création', (tester) async {
      final server = SuppliersApi()..roles = 'agency/roles_accountant';
      await openSuppliers(tester, RouteName.agencySuppliers, server: server);
      expect(find.text('[TEST] Plomberie D'), findsOneWidget);
      expect(find.text('Nouveau'), findsNothing);
    });
  });
}

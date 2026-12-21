import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'suppliers_api.dart';
import 'suppliers_harness.dart';

const _args = ResourceArgs(profileId);

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(AppSheet), matching: find.text(text));

void main() {
  group('fiche · infos', () {
    testWidgets('profil, métiers, coordonnées et actions de statut', (
      tester,
    ) async {
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        size: const Size(320, 1600),
        textScale: 1.3,
      );
      expect(find.text('[TEST] Plomberie Mobile'), findsWidgets);
      expect(find.text('Plomberie'), findsOneWidget);
      expect(find.text('Oui'), findsOneWidget);
      expect(find.text('30 jours'), findsOneWidget);
      expect(find.text('Intervient sous 24 h.'), findsOneWidget);
      expect(find.text('contact@plomberie-mobile.test'), findsOneWidget);
      expect(find.text('+22997000011'), findsOneWidget);
      expect(find.textContaining('12 rue des Artisans'), findsOneWidget);
      expect(find.text('Appeler'), findsOneWidget);
      expect(find.text('Écrire'), findsOneWidget);
      expect(find.text('Modifier'), findsOneWidget);
      expect(find.textContaining('n’est jamais supprimé'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('coordonnées illisibles : signalées, le reste reste affiché', (
      tester,
    ) async {
      final server = SuppliersApi()
        ..failures['GET /parties/$partyId'] = [
          const ApiException(
            statusCode: 500,
            code: 'server_error',
            message: 'Le serveur ne répond pas.',
          ),
        ];
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        server: server,
      );
      expect(
        find.textContaining('Coordonnées non vérifiables'),
        findsOneWidget,
      );
      expect(find.text('Plomberie'), findsOneWidget);
      expect(find.text('Appeler'), findsNothing);
    });

    testWidgets('suspension : confirmation puis POST sans corps', (
      tester,
    ) async {
      final (app, _) = await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
      );
      await tapText(tester, 'Suspendre');
      expect(find.text('Suspendre ce prestataire ?'), findsOneWidget);
      expect(app.api.calls.where((call) => call.method == 'POST'), isEmpty);
      await tester.tap(_inSheet('Suspendre'));
      await tester.pumpAndSettle();
      final post = app.api.calls.singleWhere((call) => call.method == 'POST');
      expect(post.path, '$orgPrefix/suppliers/$profileId/suspend');
      expect(post.body, isNull);
      expect(find.text('Prestataire suspendu.'), findsOneWidget);
      expect(find.text('Réactiver'), findsOneWidget);
    });

    testWidgets('confirmation refusée : aucune écriture', (tester) async {
      final (app, _) = await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
      );
      await tapText(tester, 'Archiver ce prestataire');
      await tester.tap(_inSheet('Revenir'));
      await tester.pumpAndSettle();
      expect(app.api.calls.where((call) => call.method == 'POST'), isEmpty);
    });

    testWidgets('suspendu : réactivation proposée', (tester) async {
      final server = SuppliersApi()
        ..detail = supplierWith('supplier', status: 'suspended');
      final (app, _) = await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        server: server,
      );
      expect(find.text('Suspendre'), findsNothing);
      await tapText(tester, 'Réactiver');
      await tester.tap(_inSheet('Réactiver'));
      await tester.pumpAndSettle();
      expect(
        app.api.calls.singleWhere((call) => call.method == 'POST').path,
        '$orgPrefix/suppliers/$profileId/activate',
      );
    });

    testWidgets('archivé : ni réactivation ni modification', (tester) async {
      final server = SuppliersApi()
        ..detail = supplierWith('supplier', status: 'archived');
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        server: server,
      );
      expect(find.text('Réactiver'), findsNothing);
      expect(find.text('Suspendre'), findsNothing);
      expect(find.text('Archiver ce prestataire'), findsNothing);
      expect(find.text('Modifier'), findsNothing);
      expect(find.textContaining('ne peut pas être réactivé'), findsOneWidget);
    });

    testWidgets('refus 409 du serveur : message affiché', (tester) async {
      final server = SuppliersApi()
        ..failures['POST /suppliers/$profileId/archive'] = [
          supplierProblem('problem_supplier_archived', status: 409),
        ];
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        server: server,
      );
      await tapText(tester, 'Archiver ce prestataire');
      await tester.tap(_inSheet('Archiver'));
      await tester.pumpAndSettle();
      expect(find.text('État du prestataire incompatible.'), findsOneWidget);
    });

    testWidgets('comptable : lecture seule', (tester) async {
      final server = SuppliersApi()..roles = 'agency/roles_accountant';
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        server: server,
      );
      expect(find.text('Modifier'), findsNothing);
      expect(find.text('Suspendre'), findsNothing);
      expect(find.text('Archiver ce prestataire'), findsNothing);
    });

    testWidgets('fiche introuvable : erreur et « Réessayer »', (tester) async {
      final server = SuppliersApi()
        ..failures['GET /suppliers/$profileId'] = [
          const ApiException(
            statusCode: 404,
            code: 'not_found',
            message: 'Prestataire introuvable.',
          ),
        ];
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        server: server,
      );
      expect(find.text('Prestataire introuvable.'), findsOneWidget);
      await tapText(tester, 'Réessayer');
      expect(find.text('Plomberie'), findsOneWidget);
    });
  });

  group('fiche · onglets', () {
    testWidgets('interventions : filtre par partie, ligne vers la fiche', (
      tester,
    ) async {
      final (app, _) = await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
      );
      await tapText(tester, 'Interventions');
      final read = app.api.calls.lastWhere(
        (call) => call.path == '$orgPrefix/interventions',
      );
      expect(read.query?['supplier_party_id'], partyId);
      expect(find.text('[TEST] Fuite agent D'), findsOneWidget);
      await tapText(tester, '[TEST] Fuite agent D');
      expect(
        app.router.current,
        const AppLocation(
          RouteName.agencyIntervention,
          ResourceArgs('01a29877-52a0-70a2-931c-f53c87854975'),
        ),
      );
    });

    testWidgets('interventions : liste vide expliquée', (tester) async {
      final server = SuppliersApi()
        ..interventions = apiFixture('agency/suppliers/interventions_empty');
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        server: server,
      );
      await tapText(tester, 'Interventions');
      expect(
        find.text('Aucune intervention confiée à ce prestataire.'),
        findsOneWidget,
      );
    });

    testWidgets('factures : lues dans les fiches, périmètre expliqué', (
      tester,
    ) async {
      final (app, _) = await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
      );
      await tapText(tester, 'Factures');
      expect(find.text('Facture F-T1'), findsOneWidget);
      expect(find.textContaining('Total facturé'), findsOneWidget);
      expect(
        find.textContaining('terminées, facturées ou clôturées'),
        findsOneWidget,
      );
      expect(find.text('Enregistrée'), findsOneWidget);
      expect(
        app.api.calls.where(
          (call) =>
              call.path ==
              '$orgPrefix/interventions/01a29877-52a0-70a2-931c-f53c87854975',
        ),
        isNotEmpty,
      );
    });

    testWidgets('factures : fiche illisible comptée, jamais ignorée', (
      tester,
    ) async {
      final server = SuppliersApi()
        ..failures['GET /interventions/01a29877-52a0-70a2-931c-f53c87854975'] =
            [
              const ApiException(
                statusCode: 500,
                code: 'server_error',
                message: 'Le serveur ne répond pas.',
              ),
            ];
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        server: server,
      );
      await tapText(tester, 'Factures');
      expect(find.textContaining('1 fiche(s) d’intervention'), findsOneWidget);
      expect(find.text('Facture F-T1'), findsNothing);
    });

    testWidgets('documents : pièces, états et fichier joint', (tester) async {
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        size: const Size(320, 1600),
      );
      await tapText(tester, 'Documents');
      expect(
        find.text('Responsabilité civile professionnelle'),
        findsOneWidget,
      );
      expect(find.text('Valide'), findsOneWidget);
      expect(find.text('Expirée'), findsOneWidget);
      expect(find.text('À renouveler'), findsOneWidget);
      expect(find.text('Fichier joint'), findsOneWidget);
      expect(find.text('Sans fichier'), findsNWidgets(2));
      expect(find.text('Ajouter un document'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'documents : une pièce sans fichier ne propose pas d\'ouverture',
      (tester) async {
        await openSuppliers(tester, RouteName.agencySupplier, arguments: _args);
        await tapText(tester, 'Documents');
        await tapText(tester, 'Entretien de la chaudière');
        expect(_inSheet('Ouvrir le document'), findsNothing);
        expect(
          find.text('Aucun fichier n’est joint à cette pièce.'),
          findsOneWidget,
        );
        expect(_inSheet('Renouveler cette pièce'), findsOneWidget);
      },
    );

    testWidgets('documents : une pièce avec fichier propose l\'ouverture', (
      tester,
    ) async {
      await openSuppliers(tester, RouteName.agencySupplier, arguments: _args);
      await tapText(tester, 'Documents');
      await tapText(tester, 'Responsabilité civile professionnelle');
      expect(_inSheet('Ouvrir le document'), findsOneWidget);
    });

    testWidgets('documents : comptable sans ajout ni renouvellement', (
      tester,
    ) async {
      final server = SuppliersApi()..roles = 'agency/roles_accountant';
      await openSuppliers(
        tester,
        RouteName.agencySupplier,
        arguments: _args,
        server: server,
      );
      await tapText(tester, 'Documents');
      expect(find.text('Ajouter un document'), findsNothing);
      await tapText(tester, 'Responsabilité civile professionnelle');
      expect(_inSheet('Renouveler cette pièce'), findsNothing);
    });
  });
}

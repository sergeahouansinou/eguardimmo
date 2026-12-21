import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/agency/organization/models/legal_identity.dart';
import 'package:eguardimmo/features/agency/organization/models/minor_units.dart';
import 'package:eguardimmo/features/agency/organization/models/organization.dart';
import 'package:eguardimmo/features/agency/organization/services/organization_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'organization_harness.dart';

Map<String, Object?> _legalData() =>
    (apiObject('organization/legal_identity')['data']! as Map<String, Object?>);

Map<String, Object?> _expectedBody() => {
  ..._legalData(),
  'share_capital': 1000000,
  'guarantee_amount': 11000050,
};

void main() {
  group('Montants en unités mineures', () {
    test('lecture de la saisie, sans flottant', () {
      expect(MinorUnits.parse('10000', currency: 'EUR'), 1000000);
      expect(MinorUnits.parse('10 000,5', currency: 'EUR'), 1000050);
      expect(MinorUnits.parse('10000.05', currency: 'EUR'), 1000005);
      expect(MinorUnits.parse('0,07', currency: 'EUR'), 7);
      expect(MinorUnits.parse('1000000', currency: 'XOF'), 1000000);
    });

    test('saisie invalide refusée', () {
      expect(MinorUnits.parse('', currency: 'EUR'), isNull);
      expect(MinorUnits.parse('abc', currency: 'EUR'), isNull);
      expect(MinorUnits.parse('-5', currency: 'EUR'), isNull);
      expect(MinorUnits.parse('1,234', currency: 'EUR'), isNull);
      expect(MinorUnits.parse('10,5', currency: 'XOF'), isNull);
      expect(MinorUnits.parse('1000000000000000', currency: 'EUR'), isNull);
    });

    test('texte de modification', () {
      expect(MinorUnits.edit(1000000, currency: 'EUR'), '10000');
      expect(MinorUnits.edit(11000050, currency: 'EUR'), '110000,50');
      expect(MinorUnits.edit(7, currency: 'EUR'), '0,07');
      expect(MinorUnits.edit(1000000, currency: 'XOF'), '1000000');
    });
  });

  group('Modèles', () {
    test('identité légale : relecture puis corps complet identique', () {
      final identity = LegalIdentity.fromJson(_legalData());
      expect(identity.toJson(), _expectedBody());
      expect(identity.shareCapital, 1000000);
      expect(identity.vatRegime, VatRegime.normal);
    });

    test(
      'un régime de TVA inconnu est une erreur, pas une valeur par défaut',
      () {
        final json = {..._legalData(), 'vat_regime': 'inconnu'};
        expect(() => LegalIdentity.fromJson(json), throwsFormatException);
      },
    );

    test('organisation : version du logo lue dans logo_url', () {
      final json =
          (apiObject('organization/organization_with_logo')['data']!
              as Map<String, Object?>);
      expect(Organization.fromJson(json).logoVersion, logoVersion);
      final none =
          (apiObject('organization/organization')['data']!
              as Map<String, Object?>);
      expect(Organization.fromJson(none).logoVersion, isNull);
    });
  });

  group('Service', () {
    test('identité absente = null, rôle lu dans /roles', () async {
      final backend = OrgBackend(legal: null, roles: 'roles_manager');
      final snapshot = await OrganizationService(FakeApiClient(backend.handle))
          .snapshot(orgId);
      expect(snapshot.legalIdentity, isNull);
      expect(snapshot.role, 'manager');
      expect(snapshot.canEdit, isFalse);
    });

    test('un autre 404 n’est pas pris pour une identité absente', () async {
      final backend = OrgBackend(
        onWrite: (call) => call.path == '$base/legal-identity'
            ? problem(
                404,
                'organization_not_found',
                'Organisation introuvable.',
              )
            : null,
      );
      await expectLater(
        OrganizationService(FakeApiClient(backend.handle)).snapshot(orgId),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'organization_not_found',
          ),
        ),
      );
    });

    test('identifiant d’organisation invalide refusé avant tout appel', () {
      final api = FakeApiClient(OrgBackend().handle);
      expect(
        () => OrganizationService(api).snapshot('../x'),
        throwsFormatException,
      );
      expect(api.calls, isEmpty);
    });
  });

  group('Modification de l’identité légale', () {
    testWidgets('une section renvoie le corps complet, valeurs conservées', (
      tester,
    ) async {
      final backend = OrgBackend();
      backend.onWrite = (call) => call.method == 'PUT'
          ? apiFixture('organization/legal_identity_new_address')
          : null;
      final app = await pumpOrganization(tester, backend: backend);
      await tester.tap(find.byKey(const ValueKey('edit-address')));
      await tester.pumpAndSettle();
      await tester.enterText(field(0), '8 quai des Chartrons');
      await tester.enterText(field(2), '33000');
      await tester.enterText(field(3), 'Bordeaux');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      final put = app.api.calls.singleWhere((call) => call.method == 'PUT');
      expect(put.path, '$base/legal-identity');
      expect(put.body, {
        ..._expectedBody(),
        'address': {
          'line1': '8 quai des Chartrons',
          'line2': null,
          'postal_code': '33000',
          'city': 'Bordeaux',
          'country': 'FR',
        },
      });
      expect(find.text('Bordeaux'), findsOneWidget);
    });

    testWidgets('capital saisi en euros, envoyé en unités mineures', (
      tester,
    ) async {
      final app = await pumpOrganization(tester);
      await tester.tap(find.byKey(const ValueKey('edit-company')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(field(5)).controller?.text, '10000');
      await tester.enterText(field(5), '25 000,50');
      await tester.enterText(field(3), '');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      final put = app.api.calls.singleWhere((call) => call.method == 'PUT');
      final body = put.body! as Map<String, Object?>;
      expect(body['share_capital'], 2500050);
      expect(body['siret'], isNull);
      expect(body['guarantee_amount'], 11000050);
      expect(body['vat_number'], 'FR12345678901');
    });

    testWidgets('format invalide : refusé sans appel serveur', (tester) async {
      final app = await pumpOrganization(tester);
      await tester.tap(find.byKey(const ValueKey('edit-company')));
      await tester.pumpAndSettle();
      await tester.enterText(field(2), '12345');
      await tester.enterText(field(5), 'beaucoup');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.text('Le SIREN compte 9 chiffres.'), findsOneWidget);
      expect(find.text('Montant invalide.'), findsOneWidget);
      expect(app.api.calls.where((call) => call.method == 'PUT'), isEmpty);
    });

    testWidgets('422 : l’erreur s’affiche sous le champ concerné', (
      tester,
    ) async {
      final backend = OrgBackend(
        onWrite: (call) => call.method == 'PUT'
            ? apiProblem('organization/problem_validation_siren', status: 422)
            : null,
      );
      await pumpOrganization(tester, backend: backend);
      await tester.tap(find.byKey(const ValueKey('edit-company')));
      await tester.pumpAndSettle();
      await tester.enterText(field(2), '123456789');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Ce numéro SIREN est déjà utilisé par une autre agence.'),
        findsOneWidget,
      );
      expect(find.text('Société'), findsWidgets);
      expect(
        tester.widget<TextFormField>(field(2)).controller?.text,
        '123456789',
      );
    });

    testWidgets('régime de TVA : choix puis PUT complet', (tester) async {
      final backend = OrgBackend(
        onWrite: (call) => call.method == 'PUT'
            ? apiFixture('organization/legal_identity')
            : null,
      );
      final app = await pumpOrganization(tester, backend: backend);
      await tester.tap(find.text('Régime de TVA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Franchise en base'));
      await tester.pumpAndSettle();
      final put = app.api.calls.singleWhere((call) => call.method == 'PUT');
      expect(put.body, {..._expectedBody(), 'vat_regime': 'franchise'});
    });

    testWidgets('403 à l’écriture : message affiché, rien n’est modifié', (
      tester,
    ) async {
      final backend = OrgBackend(
        onWrite: (call) => call.method == 'PUT'
            ? apiProblem('organization/problem_role_forbidden', status: 403)
            : null,
      );
      await pumpOrganization(tester, backend: backend);
      await tester.tap(find.text('TVA sur les débits'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui'));
      await tester.pumpAndSettle();
      expect(
        find.text('Votre rôle ne permet pas cette action.'),
        findsOneWidget,
      );
      expect(find.text('Non'), findsOneWidget);
    });
  });
}

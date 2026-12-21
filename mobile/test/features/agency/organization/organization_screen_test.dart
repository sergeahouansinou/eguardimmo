import 'package:dio/dio.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/core/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'organization_harness.dart';

int _count(OrgApp app, String method, String path) => app.api.calls
    .where((call) => call.method == method && call.path == path)
    .length;

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
}

void main() {
  group('Affichage', () {
    testWidgets('en-tête, pays, devise, fuseau et identité légale', (
      tester,
    ) async {
      await pumpOrganization(tester);
      expect(find.text('Informations de l’agence'), findsOneWidget);
      expect(find.text('Agence du Port'), findsOneWidget);
      expect(find.textContaining('ne se modifie pas'), findsOneWidget);
      expect(find.text('France'), findsNWidgets(2));
      expect(find.text('EUR'), findsOneWidget);
      expect(find.text('Paris (France)'), findsOneWidget);
      expect(find.text('Cabinet Delmas'), findsOneWidget);
      expect(find.text('912345678'), findsOneWidget);
      expect(find.text('FR12345678901'), findsOneWidget);
      expect(
        find.text(Formatters.money(1000000, currency: 'EUR')),
        findsOneWidget,
      );
      expect(
        find.text(Formatters.money(11000050, currency: 'EUR')),
        findsOneWidget,
      );
      expect(find.text('30 jours'), findsOneWidget);
    });

    testWidgets('aucune promesse sur les horaires ni « bientôt »', (
      tester,
    ) async {
      await pumpOrganization(tester);
      expect(find.textContaining('bientôt', findRichText: true), findsNothing);
      expect(find.textContaining('Bientôt'), findsNothing);
      expect(find.textContaining('ouverture'), findsNothing);
      expect(find.textContaining('site'), findsNothing);
    });

    testWidgets('identité légale absente : état explicite et création', (
      tester,
    ) async {
      final app = await pumpOrganization(
        tester,
        backend: OrgBackend(legal: null),
      );
      expect(
        find.text('L’identité légale de l’agence n’est pas encore renseignée.'),
        findsOneWidget,
      );
      expect(find.text('Société'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('create-legal-identity')));
      await tester.pumpAndSettle();
      await tester.enterText(field(0), 'Agence du Port SARL');
      await tester.enterText(field(1), '24 avenue de la République');
      await tester.enterText(field(2), '75011');
      await tester.enterText(field(3), 'Paris');
      expect(
        tester.widget<TextFormField>(field(4)).controller?.text,
        'FR',
        reason: 'le pays de l’agence est proposé',
      );
      await tester.enterText(field(5), '912345678');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      final put = app.api.calls.singleWhere((call) => call.method == 'PUT');
      expect(put.path, '$base/legal-identity');
      expect(put.body, {
        'legal_name': 'Agence du Port SARL',
        'address': {
          'line1': '24 avenue de la République',
          'line2': null,
          'postal_code': '75011',
          'city': 'Paris',
          'country': 'FR',
        },
        'phone': null,
        'contact_email': null,
        'siren': '912345678',
        'siret': null,
        'vat_number': null,
        'legal_form': null,
        'share_capital': null,
        'registry_city': null,
        'professional_card_number': null,
        'professional_card_issuer': null,
        'guarantee_provider': null,
        'guarantee_amount': null,
        'vat_regime': 'normal',
        'vat_on_debits': false,
        'payment_terms_days': null,
      });
      expect(find.text('Société'), findsOneWidget);
    });

    testWidgets('chargement en échec : message et reprise', (tester) async {
      var failing = true;
      final backend = OrgBackend(
        onWrite: (call) =>
            failing && call.path == base ? networkFailure() : null,
      );
      await pumpOrganization(tester, backend: backend);
      expect(find.text('Réessayer'), findsOneWidget);
      failing = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Agence du Port'), findsOneWidget);
    });

    testWidgets('403 role_forbidden affiché clairement', (tester) async {
      final backend = OrgBackend(
        onWrite: (call) => call.path == base
            ? apiProblem('organization/problem_role_forbidden', status: 403)
            : null,
      );
      await pumpOrganization(tester, backend: backend);
      expect(
        find.text('Votre rôle ne permet pas cette action.'),
        findsOneWidget,
      );
    });
  });

  group('Logo', () {
    testWidgets('envoi multipart, aperçu et rechargement des profils', (
      tester,
    ) async {
      final picker = FakePhotoPicker((bytes: pngHeader(), name: 'logo.png'));
      final backend = OrgBackend();
      backend.onWrite = (call) {
        if (call.method == 'POST' && call.path == '$base/logo') {
          backend.organization = 'organization_with_logo';
          return apiFixture('organization/organization_with_logo');
        }
        return null;
      };
      final app = await pumpOrganization(
        tester,
        backend: backend,
        photoPicker: picker,
      );
      expect(find.text('Ajouter un logo'), findsOneWidget);
      expect(find.text('Supprimer le logo'), findsNothing);
      final before = _count(app, 'GET', '/me/profiles');

      await tester.tap(find.text('Galerie'));
      await tester.pumpAndSettle();

      final post = app.api.calls.singleWhere((call) => call.method == 'POST');
      expect(post.path, '$base/logo');
      final file = (post.body! as FormData).files.single;
      expect(file.key, 'file');
      expect(file.value.filename, 'logo.png');
      expect(file.value.contentType.toString(), 'image/png');
      expect(file.value.length, pngHeader().length);
      expect(_count(app, 'GET', '/me/profiles'), before + 1);
      expect(find.text('Changer le logo'), findsOneWidget);
      expect(find.text('Supprimer le logo'), findsOneWidget);
      expect(
        app.api.calls.any(
          (call) =>
              call.method == 'DOWNLOAD' &&
              call.path == '$base/logo?v=$logoVersion',
        ),
        isTrue,
        reason: 'l’aperçu charge le nouveau logo (version du serveur)',
      );
    });

    testWidgets('refus du serveur : message affiché, profils intacts', (
      tester,
    ) async {
      final picker = FakePhotoPicker((bytes: pngHeader(), name: 'logo.png'));
      final app = await pumpOrganization(
        tester,
        backend: OrgBackend(
          onWrite: (call) => call.method == 'POST'
              ? apiProblem('organization/problem_logo_invalid', status: 422)
              : null,
        ),
        photoPicker: picker,
      );
      final before = _count(app, 'GET', '/me/profiles');
      await tester.tap(find.text('Galerie'));
      await tester.pumpAndSettle();
      expect(
        find.text('Le logo doit mesurer 2000 × 2000 pixels au plus.'),
        findsOneWidget,
      );
      expect(_count(app, 'GET', '/me/profiles'), before);
    });

    testWidgets('suppression confirmée puis rechargement des profils', (
      tester,
    ) async {
      final backend = OrgBackend(organization: 'organization_with_logo');
      backend.onWrite = (call) {
        if (call.method == 'DELETE' && call.path == '$base/logo') {
          backend.organization = 'organization';
          return apiFixture('organization/organization');
        }
        return null;
      };
      final app = await pumpOrganization(tester, backend: backend);
      final before = _count(app, 'GET', '/me/profiles');

      await tester.tap(find.text('Supprimer le logo'));
      await tester.pumpAndSettle();
      expect(find.text('Supprimer le logo ?'), findsOneWidget);
      await tester.tap(find.text('Conserver'));
      await tester.pumpAndSettle();
      expect(app.api.calls.where((c) => c.method == 'DELETE'), isEmpty);

      await tester.tap(find.text('Supprimer le logo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();

      expect(app.api.calls.where((c) => c.method == 'DELETE'), hasLength(1));
      expect(find.text('Ajouter un logo'), findsOneWidget);
      expect(find.text('Supprimer le logo'), findsNothing);
      expect(_count(app, 'GET', '/me/profiles'), before + 1);
    });
  });

  group('Fuseau horaire', () {
    testWidgets('choix dans la liste puis PATCH', (tester) async {
      final backend = OrgBackend();
      backend.onWrite = (call) {
        if (call.method == 'PATCH') {
          return apiFixture('organization/organization_timezone');
        }
        return null;
      };
      final app = await pumpOrganization(tester, backend: backend);
      await tester.tap(find.text('Fuseau horaire'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Porto-Novo (Bénin)'));
      await tester.pumpAndSettle();
      final patch = app.api.calls.singleWhere((call) => call.method == 'PATCH');
      expect(patch.path, base);
      expect(patch.body, {'timezone': 'Africa/Porto-Novo'});
      expect(find.text('Porto-Novo (Bénin)'), findsOneWidget);
    });
  });

  group('Sécurité de l’équipe', () {
    testWidgets('avertissement, confirmation puis PUT /security', (
      tester,
    ) async {
      final backend = OrgBackend();
      backend.onWrite = (call) => call.path == '$base/security'
          ? apiFixture('organization/organization_two_factor')
          : null;
      final app = await pumpOrganization(tester, backend: backend);
      await _scrollTo(tester, find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.textContaining('vous compris'), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(app.api.calls.where((c) => c.method == 'PUT'), isEmpty);

      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exiger'));
      await tester.pumpAndSettle();
      final put = app.api.calls.singleWhere((call) => call.method == 'PUT');
      expect(put.path, '$base/security');
      expect(put.body, {'two_factor_required': true});
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
    });

    testWidgets('refus du serveur : message, interrupteur inchangé', (
      tester,
    ) async {
      final backend = OrgBackend(
        onWrite: (call) => call.path == '$base/security'
            ? apiProblem('organization/problem_role_forbidden', status: 403)
            : null,
      );
      await pumpOrganization(tester, backend: backend);
      await _scrollTo(tester, find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exiger'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Votre rôle ne permet pas cette action.'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Votre rôle ne permet pas cette action.'),
        findsOneWidget,
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
    });
  });

  group('Lecture seule', () {
    testWidgets('un gestionnaire voit tout sans bouton d’écriture', (
      tester,
    ) async {
      final app = await pumpOrganization(
        tester,
        backend: OrgBackend(roles: 'roles_manager'),
      );
      expect(find.text('Cabinet Delmas'), findsOneWidget);
      expect(find.text('Paris (France)'), findsOneWidget);
      expect(
        find.textContaining('Seuls les titulaires et les administrateurs'),
        findsOneWidget,
      );
      expect(find.widgetWithText(AppButton, 'Modifier'), findsNothing);
      expect(find.text('Logo'), findsNothing);
      expect(find.byType(SwitchListTile), findsNothing);
      expect(find.text('Double authentification exigée'), findsOneWidget);
      await tester.tap(find.text('Fuseau horaire'));
      await tester.pumpAndSettle();
      expect(find.text('Porto-Novo (Bénin)'), findsNothing);
      expect(
        app.api.calls.where(
          (call) => call.method != 'GET' && call.method != 'DOWNLOAD',
        ),
        isEmpty,
      );
    });

    testWidgets('identité absente sans droit : pas de bouton de création', (
      tester,
    ) async {
      await pumpOrganization(
        tester,
        backend: OrgBackend(roles: 'roles_manager', legal: null),
      );
      expect(
        find.text('L’identité légale de l’agence n’est pas encore renseignée.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('create-legal-identity')), findsNothing);
    });
  });

  group('Écran étroit', () {
    for (final width in [320.0, 375.0]) {
      testWidgets('${width.toInt()} px, texte agrandi : aucun débordement', (
        tester,
      ) async {
        await pumpOrganization(tester, size: Size(width, 3200), textScale: 1.3);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('edit-company')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Raison sociale'), findsWidgets);
      });
    }

    testWidgets('320 px en lecture seule : aucun débordement', (tester) async {
      await pumpOrganization(
        tester,
        backend: OrgBackend(roles: 'roles_manager'),
        size: const Size(320, 3200),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

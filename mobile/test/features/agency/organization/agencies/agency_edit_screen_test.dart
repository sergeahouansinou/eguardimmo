import 'dart:async';

import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/widgets/skeleton.dart';
import 'package:eguardimmo/features/agency/organization/agencies/screens/agency_edit_screen.dart';
import 'package:eguardimmo/features/agency/organization/services/organization_service.dart';
import 'package:eguardimmo/features/agency/organization/viewmodels/organization_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';
import 'agencies_harness.dart';

Widget _page() => ChangeNotifierProvider(
  create: (c) =>
      OrganizationViewModel(c.read<OrganizationService>(), portId)..load(),
  child: const AgencyEditScreen(),
);

Future<AgenciesApp> _pump(
  WidgetTester tester, {
  AgenciesBackend? backend,
  FakePhotoPicker? picker,
  String? active = portId,
  Size size = const Size(390, 900),
  double textScale = 1,
  bool settle = true,
}) => pumpAgencies(
  tester,
  page: _page,
  backend: backend,
  picker: picker,
  activeOrganization: active,
  size: size,
  textScale: textScale,
  settle: settle,
);

Finder _field(String key) => find.byKey(ValueKey('edit-$key'));

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  final scrollable = find.byType(Scrollable).first;
  if (finder.evaluate().isEmpty) {
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(finder, 300, scrollable: scrollable);
  }
  await tester.ensureVisible(finder);
  await tester.pump();
}

Future<String> _text(WidgetTester tester, String key) async {
  await _reveal(tester, _field(key));
  return tester
      .widget<TextField>(
        find.descendant(of: _field(key), matching: find.byType(TextField)),
      )
      .controller!
      .text;
}

Future<void> _enter(WidgetTester tester, String key, String value) async {
  await _reveal(tester, _field(key));
  await tester.enterText(_field(key), value);
  await tester.pump();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.text('Sauvegarder'));
  await tester.pumpAndSettle();
}

Map<String, Object?> _identityBody() {
  final data =
      (apiFixture('organization/legal_identity')! as Map)['data']!
          as Map<String, Object?>;
  return {...data, 'share_capital': 1000000, 'guarantee_amount': 11000050};
}

Object? _putOk(RecordedCall call) =>
    call.method == 'PUT' && call.path == '/org/$portId/legal-identity'
    ? apiFixture('organization/legal_identity')
    : null;

PickedPhoto _photo(int side) =>
    (bytes: pngHeader(width: side, height: side), name: 'logo.png');

void main() {
  group('Contenu', () {
    testWidgets('en-tête, informations figées et champs préremplis', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Mon agence'), findsOneWidget);
      expect(find.text('Agence du Port'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.byTooltip('Changer le logo'), findsOneWidget);
      expect(find.text('Agence'), findsOneWidget);
      expect(find.text('France'), findsOneWidget);
      expect(find.text('Euro (€)'), findsOneWidget);
      expect(
        find.text('Le type de compte et le pays ne se modifient pas.'),
        findsOneWidget,
      );
      expect(await _text(tester, 'legal'), 'Cabinet Delmas');
      expect(await _text(tester, 'siren'), '912345678');
      expect(await _text(tester, 'siret'), '91234567800012');
      expect(await _text(tester, 'tva'), 'FR12345678901');
      expect(await _text(tester, 'carte'), 'CPI 7501 2018 000 000 123');
      expect(await _text(tester, 'adr'), '24 avenue de la République');
      expect(await _text(tester, 'cp'), '75011');
      expect(await _text(tester, 'ville'), 'Paris');
      expect(await _text(tester, 'mail'), 'contact@delmas.example');
      expect(await _text(tester, 'tel'), '+33 1 00 00 00 21');
      for (final title in [
        'Identité légale',
        'Siège',
        'Contact',
        'Réseaux sociaux',
      ]) {
        await _reveal(tester, find.text(title));
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('Sauvegarder'), findsOneWidget);
    });

    testWidgets('pas de badge « Active » pour une agence non active', (
      tester,
    ) async {
      await _pump(tester, active: boissyId);
      expect(find.text('Active'), findsNothing);
    });

    testWidgets('chargement : squelette', (tester) async {
      final gate = Completer<Object?>();
      await _pump(
        tester,
        settle: false,
        backend: AgenciesBackend(
          onCall: (call) => call.method == 'GET' && call.path == '/org/$portId'
              ? gate.future
              : null,
        ),
      );
      expect(find.byType(Skeleton), findsOneWidget);
      expect(find.text('Cabinet Delmas'), findsNothing);
      gate.complete(apiFixture('organization/organization'));
      await tester.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
      expect(find.text('Mon agence'), findsOneWidget);
      expect(await _text(tester, 'legal'), 'Cabinet Delmas');
    });

    testWidgets('échec puis reprise', (tester) async {
      var calls = 0;
      await _pump(
        tester,
        backend: AgenciesBackend(
          onCall: (call) =>
              call.method == 'GET' &&
                  call.path == '/org/$portId' &&
                  ++calls == 1
              ? networkFailure()
              : null,
        ),
      );
      expect(
        find.text('Connexion impossible. Vérifiez votre réseau et réessayez.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Sauvegarder'), findsOneWidget);
    });

    testWidgets(
      'sans identité légale : raison sociale reprise du nom, reste vide',
      (tester) async {
        await _pump(tester, backend: AgenciesBackend(legal: null));
        expect(await _text(tester, 'legal'), 'Agence du Port');
        expect(await _text(tester, 'siren'), '');
        expect(await _text(tester, 'adr'), '');
      },
    );

    testWidgets('rôle sans droit d’écriture : lecture seule', (tester) async {
      final app = await _pump(
        tester,
        backend: AgenciesBackend(roles: 'organization/roles_manager'),
      );
      expect(find.text(AgencyEditScreen.readOnlyNotice), findsOneWidget);
      expect(find.byTooltip('Changer le logo'), findsNothing);
      await tester.tap(find.text('Sauvegarder'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(app.writes(), isEmpty);
    });

    for (final (label, size, scale) in [
      ('320 px', const Size(320, 700), 1.0),
      ('200 % de texte', const Size(375, 900), 2.0),
    ]) {
      testWidgets('aucun débordement à $label', (tester) async {
        await _pump(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Validations', () {
    testWidgets('champs obligatoires et formats : rien n’est envoyé', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _enter(tester, 'legal', ' ');
      await _enter(tester, 'siren', '12345');
      await _enter(tester, 'siret', '123');
      await _enter(tester, 'adr', '');
      await _enter(tester, 'cp', '');
      await _enter(tester, 'ville', '');
      await _enter(tester, 'mail', 'pas-un-mail');
      await _enter(tester, 'tel', '12');
      await _enter(tester, 'site', 'ftp://exemple.fr');
      await _enter(tester, 'tva', 'x');
      await _save(tester);
      for (final message in [
        'La raison sociale est obligatoire.',
        'Le SIREN comporte 9 chiffres.',
        'Le SIRET comporte 14 chiffres.',
        'L’adresse est obligatoire.',
        'Le code postal est obligatoire.',
        'La ville est obligatoire.',
        'Saisissez une adresse e-mail valide.',
        'Saisissez un numéro valide.',
        'L’adresse doit commencer par https://',
      ]) {
        await _reveal(tester, find.text(message));
        expect(find.text(message), findsOneWidget, reason: message);
      }
      expect(app.writes(), isEmpty);
    });

    testWidgets('SIREN saisi avec espaces : accepté et envoyé sans espaces', (
      tester,
    ) async {
      final app = await _pump(tester, backend: AgenciesBackend(onCall: _putOk));
      await _enter(tester, 'siren', '912 345 678');
      await _save(tester);
      expect(
        (app.calls('PUT', '/org/$portId/legal-identity').single.body!
            as Map)['siren'],
        '912345678',
      );
    });
  });

  group('Sauvegarde', () {
    testWidgets(
      'chemin nominal : remplacement complet, rien d’autre ne bouge',
      (tester) async {
        final app = await _pump(
          tester,
          backend: AgenciesBackend(onCall: _putOk),
        );
        final profilesBefore = app.calls('GET', '/me/profiles').length;
        await _enter(tester, 'mail', 'nouveau@delmas.example');
        await _save(tester);
        expect(app.calls('PUT', '/org/$portId/legal-identity').single.body, {
          ..._identityBody(),
          'contact_email': 'nouveau@delmas.example',
        });
        expect(find.text('Agence modifiée avec succès'), findsOneWidget);
        expect(app.calls('GET', '/me/profiles').length, profilesBefore + 1);
      },
    );

    testWidgets('sans identité légale : première saisie complète', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        backend: AgenciesBackend(legal: null, onCall: _putOk),
      );
      await _enter(tester, 'siren', '912345678');
      await _enter(tester, 'adr', '24 avenue de la République');
      await _enter(tester, 'cp', '75011');
      await _enter(tester, 'ville', 'Paris');
      await _enter(tester, 'mail', 'contact@delmas.example');
      await _enter(tester, 'tel', '01 45 69 00 12');
      await _save(tester);
      expect(app.calls('PUT', '/org/$portId/legal-identity').single.body, {
        'legal_name': 'Agence du Port',
        'address': {
          'line1': '24 avenue de la République',
          'line2': null,
          'postal_code': '75011',
          'city': 'Paris',
          'country': 'FR',
        },
        'phone': '01 45 69 00 12',
        'contact_email': 'contact@delmas.example',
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
    });

    testWidgets('champs que le serveur ne conserve pas : dit honnêtement', (
      tester,
    ) async {
      final app = await _pump(tester, backend: AgenciesBackend(onCall: _putOk));
      await _enter(tester, 'site', 'https://www.delmas.example');
      await _enter(tester, 'fb', 'https://facebook.com/delmas');
      await _save(tester);
      final body =
          app.calls('PUT', '/org/$portId/legal-identity').single.body! as Map;
      expect(body.keys, isNot(contains('website')));
      expect(find.text('Agence modifiée avec succès'), findsNothing);
      expect(
        find.text(
          'Enregistré, sauf : Site internet, Facebook. Le serveur ne conserve pas encore ces informations.',
        ),
        findsWidgets,
      );
    });

    testWidgets('refus par champ : l’erreur du serveur est sous le champ', (
      tester,
    ) async {
      await _pump(
        tester,
        backend: AgenciesBackend(
          onCall: (call) =>
              call.method == 'PUT' && call.path == '/org/$portId/legal-identity'
              ? apiProblem('organization/problem_validation_siren', status: 422)
              : null,
        ),
      );
      await _save(tester);
      await _reveal(
        tester,
        find.text('Ce numéro SIREN est déjà utilisé par une autre agence.'),
      );
      expect(
        find.text('Ce numéro SIREN est déjà utilisé par une autre agence.'),
        findsOneWidget,
      );
      expect(find.text('Agence modifiée avec succès'), findsNothing);
    });

    testWidgets('refus du rôle : message en tête, aucun faux succès', (
      tester,
    ) async {
      await _pump(
        tester,
        backend: AgenciesBackend(
          onCall: (call) =>
              call.method == 'PUT' && call.path == '/org/$portId/legal-identity'
              ? apiProblem('organization/problem_role_forbidden', status: 403)
              : null,
        ),
      );
      await _save(tester);
      expect(
        find.text('Votre rôle ne permet pas cette action.'),
        findsOneWidget,
      );
      expect(find.text('Agence modifiée avec succès'), findsNothing);
    });
  });

  group('Logo', () {
    testWidgets('changement : envoi puis confirmation', (tester) async {
      final app = await _pump(
        tester,
        picker: FakePhotoPicker(_photo(640)),
        backend: AgenciesBackend(
          onCall: (call) =>
              call.method == 'POST' && call.path == '/org/$portId/logo'
              ? apiFixture('organization/organization_with_logo')
              : null,
        ),
      );
      await tester.tap(find.byTooltip('Changer le logo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajouter une photo'), findsOneWidget);
      await tester.tap(find.text('Galerie photo'));
      await tester.pumpAndSettle();
      expect(app.calls('POST', '/org/$portId/logo'), hasLength(1));
      expect(find.text('Logo mis à jour'), findsOneWidget);
    });

    testWidgets('refus du serveur : message, pas de succès', (tester) async {
      await _pump(
        tester,
        picker: FakePhotoPicker(_photo(640)),
        backend: AgenciesBackend(
          onCall: (call) =>
              call.method == 'POST' && call.path == '/org/$portId/logo'
              ? apiProblem('organization/problem_logo_invalid', status: 422)
              : null,
        ),
      );
      await tester.tap(find.byTooltip('Changer le logo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appareil photo'));
      await tester.pumpAndSettle();
      expect(find.text('Logo mis à jour'), findsNothing);
      expect(
        find.text('Le logo doit mesurer 2000 × 2000 pixels au plus.'),
        findsOneWidget,
      );
    });
  });
}

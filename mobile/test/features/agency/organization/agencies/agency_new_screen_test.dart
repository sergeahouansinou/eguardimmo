import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/features/agency/organization/agencies/screens/agency_new_screen.dart';
import 'package:eguardimmo/features/agency/organization/agencies/viewmodels/agency_creation_viewmodel.dart';
import 'package:eguardimmo/features/agency/organization/services/organization_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';
import 'agencies_harness.dart';

Widget _page() => ChangeNotifierProvider(
  create: (c) => AgencyCreationViewModel(c.read<OrganizationService>()),
  child: const AgencyNewScreen(),
);

Future<AgenciesApp> _pump(
  WidgetTester tester, {
  AgenciesBackend? backend,
  FakePhotoPicker? picker,
  Size size = const Size(390, 900),
  double textScale = 1,
}) => pumpAgencies(
  tester,
  page: _page,
  backend: backend,
  picker: picker,
  size: size,
  textScale: textScale,
);

Future<void> _create(WidgetTester tester) async {
  await tester.tap(find.text('Créer l’agence'));
  await tester.pumpAndSettle();
}

Object? _created(RecordedCall call) =>
    call.method == 'POST' && call.path == '/organizations'
    ? apiFixture('agencies/organization_created')
    : null;

PickedPhoto _photo(int side) =>
    (bytes: pngHeader(width: side, height: side), name: 'logo.png');

void main() {
  group('Contenu', () {
    testWidgets('champs, pays figé, titulaire prérempli et note', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Nouvelle agence'), findsOneWidget);
      expect(find.textContaining('Type de compte'), findsOneWidget);
      expect(find.text('Agence'), findsOneWidget);
      expect(find.text('Bailleur individuel'), findsOneWidget);
      expect(
        find.text(
          'Une agence peut inviter des collaborateurs et gérer des mandats.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Raison sociale'), findsOneWidget);
      expect(find.text('ex : SK Real Estate'), findsOneWidget);
      expect(find.text('France'), findsOneWidget);
      expect(find.text('Logo'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('new-first')))
            .controller!
            .text,
        'Jeanne',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('new-last')))
            .controller!
            .text,
        'Martin',
      );
      expect(
        find.textContaining(
          'Le SIREN et l’adresse du siège se renseignent après la création',
        ),
        findsOneWidget,
      );
      expect(find.text('Créer l’agence'), findsOneWidget);
    });

    testWidgets('bailleur individuel : libellé et aide changent', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Bailleur individuel'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nom du compte'), findsOneWidget);
      expect(find.textContaining('Raison sociale'), findsNothing);
      expect(
        find.text('Un bailleur individuel n’a qu’un seul membre, sans équipe.'),
        findsOneWidget,
      );
    });

    for (final (label, size, scale) in [
      ('320 px', const Size(320, 700), 1.0),
      ('200 % de texte', const Size(375, 900), 2.0),
    ]) {
      testWidgets('aucun débordement à $label', (tester) async {
        await _pump(tester, size: size, textScale: scale);
        await _create(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Validations', () {
    testWidgets('nom trop court, prénom et nom absents : rien n’est envoyé', (
      tester,
    ) async {
      final app = await _pump(tester);
      await tester.enterText(find.byKey(const ValueKey('new-first')), '');
      await tester.enterText(find.byKey(const ValueKey('new-last')), ' ');
      await tester.enterText(find.byKey(const ValueKey('new-name')), 'A');
      await _create(tester);
      expect(find.text(AgencyNewScreen.nameTooShort), findsOneWidget);
      expect(find.text(AgencyNewScreen.firstNameMissing), findsOneWidget);
      expect(find.text(AgencyNewScreen.lastNameMissing), findsOneWidget);
      expect(app.writes(), isEmpty);
    });

    testWidgets('aucune erreur avant la première tentative', (tester) async {
      await _pump(tester);
      expect(find.text(AgencyNewScreen.nameTooShort), findsNothing);
    });
  });

  group('Création', () {
    testWidgets('chemin nominal : envoi, profils rechargés, retour', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        backend: AgenciesBackend(onCall: _created),
      );
      final profilesBefore = app.calls('GET', '/me/profiles').length;
      await tester.enterText(
        find.byKey(const ValueKey('new-name')),
        '  SK Real Estate ',
      );
      await _create(tester);
      final posts = app.calls('POST', '/organizations');
      expect(posts, hasLength(1));
      expect(posts.single.body, {
        'kind': 'agency',
        'name': 'SK Real Estate',
        'country': 'FR',
        'first_name': 'Jeanne',
        'last_name': 'Martin',
      });
      expect(
        find.text('Agence créée : vous en êtes le titulaire'),
        findsOneWidget,
      );
      expect(find.text('Accueil'), findsOneWidget);
      expect(app.calls('GET', '/me/profiles').length, profilesBefore + 1);
    });

    testWidgets('bailleur individuel : kind individual envoyé', (tester) async {
      final app = await _pump(
        tester,
        backend: AgenciesBackend(onCall: _created),
      );
      await tester.tap(find.text('Bailleur individuel'));
      await tester.enterText(
        find.byKey(const ValueKey('new-name')),
        'Mes biens',
      );
      await _create(tester);
      expect(
        (app.calls('POST', '/organizations').single.body! as Map)['kind'],
        'individual',
      );
    });

    testWidgets('avec logo : l’agence est créée puis le logo envoyé', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        picker: FakePhotoPicker(_photo(640)),
        backend: AgenciesBackend(
          onCall: (call) =>
              _created(call) ??
              (call.method == 'POST' && call.path == '/org/$createdId/logo'
                  ? apiFixture('organization/organization_with_logo')
                  : null),
        ),
      );
      await tester.tap(find.text('Logo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajouter une photo'), findsOneWidget);
      await tester.tap(find.text('Galerie photo'));
      await tester.pumpAndSettle();
      expect(find.text('Logo'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('new-name')),
        'SK Real Estate',
      );
      await _create(tester);
      expect(app.writes().map((call) => '${call.method} ${call.path}'), [
        'POST /organizations',
        'POST /org/$createdId/logo',
      ]);
      expect(
        find.text('Agence créée : vous en êtes le titulaire'),
        findsOneWidget,
      );
    });

    testWidgets('logo refusé par le serveur : l’agence existe, le dit', (
      tester,
    ) async {
      await _pump(
        tester,
        picker: FakePhotoPicker(_photo(640)),
        backend: AgenciesBackend(
          onCall: (call) =>
              _created(call) ??
              (call.method == 'POST' && call.path == '/org/$createdId/logo'
                  ? apiProblem('organization/problem_logo_invalid', status: 422)
                  : null),
        ),
      );
      await tester.tap(find.text('Logo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appareil photo'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('new-name')),
        'SK Real Estate',
      );
      await _create(tester);
      expect(
        find.textContaining('Agence créée, mais son logo n’a pas été envoyé'),
        findsOneWidget,
      );
    });

    testWidgets('image trop petite : message, aucun envoi', (tester) async {
      final app = await _pump(tester, picker: FakePhotoPicker(_photo(8)));
      await tester.tap(find.text('Logo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Galerie photo'));
      await tester.pumpAndSettle();
      expect(
        find.text('Le logo doit mesurer entre 16 et 2000 pixels de côté.'),
        findsOneWidget,
      );
      expect(app.writes(), isEmpty);
    });

    testWidgets('« Fermer » referme la feuille sans rien choisir', (
      tester,
    ) async {
      final picker = FakePhotoPicker(_photo(640));
      await _pump(tester, picker: picker);
      await tester.tap(find.text('Logo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('Ajouter une photo'), findsNothing);
      expect(picker.sources, isEmpty);
    });
  });

  group('Refus du serveur', () {
    testWidgets('limite d’organisations : message du serveur, on reste', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        backend: AgenciesBackend(
          onCall: (call) =>
              call.method == 'POST' && call.path == '/organizations'
              ? apiProblem(
                  'agencies/problem_organization_limit_reached',
                  status: 403,
                )
              : null,
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('new-name')),
        'SK Real Estate',
      );
      await _create(tester);
      expect(
        find.textContaining(
          'Vous avez atteint le nombre maximal d\'organisations',
        ),
        findsOneWidget,
      );
      expect(find.text('Nouvelle agence'), findsOneWidget);
      expect(
        find.text('Agence créée : vous en êtes le titulaire'),
        findsNothing,
      );
      expect(app.calls('POST', '/organizations'), hasLength(1));
    });

    testWidgets('erreur de champ : affichée sous le nom', (tester) async {
      await _pump(
        tester,
        backend: AgenciesBackend(
          onCall: (call) =>
              call.method == 'POST' && call.path == '/organizations'
              ? apiProblem('agencies/problem_validation_name', status: 422)
              : null,
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('new-name')),
        'SK Real Estate',
      );
      await _create(tester);
      expect(
        find.text('Le champ nom doit contenir au moins 2 caractères.'),
        findsOneWidget,
      );
    });

    testWidgets('panne réseau : message, aucun faux succès', (tester) async {
      await _pump(
        tester,
        backend: AgenciesBackend(
          onCall: (call) =>
              call.method == 'POST' && call.path == '/organizations'
              ? networkFailure()
              : null,
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('new-name')),
        'SK Real Estate',
      );
      await _create(tester);
      expect(
        find.text('Connexion impossible. Vérifiez votre réseau et réessayez.'),
        findsOneWidget,
      );
      expect(find.text('Accueil'), findsNothing);
    });
  });
}

import 'dart:async';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/widgets/skeleton.dart';
import 'package:eguardimmo/features/agency/organization/agencies/screens/agencies_screen.dart';
import 'package:eguardimmo/features/agency/organization/agencies/viewmodels/agencies_viewmodel.dart';
import 'package:eguardimmo/features/agency/organization/agencies/widgets/agency_tile.dart';
import 'package:eguardimmo/features/agency/organization/services/organization_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../../helpers/fakes.dart';
import 'agencies_harness.dart';

Widget _page() => ChangeNotifierProvider(
  create: (c) => AgenciesViewModel(c.read<OrganizationService>())..load(),
  child: const AgenciesScreen(),
);

Future<AgenciesApp> _pump(
  WidgetTester tester, {
  AgenciesBackend? backend,
  String? active = portId,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool settle = true,
}) => pumpAgencies(
  tester,
  page: _page,
  backend: backend,
  activeOrganization: active,
  size: size,
  textScale: textScale,
  settle: settle,
);

Finder _tile(String name) =>
    find.descendant(of: find.byType(AgencyTile), matching: find.text(name));

bool _isProfiles(RecordedCall call) =>
    call.method == 'GET' && call.path == '/me/profiles';

Future<void> _confirm(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  group('Contenu', () {
    testWidgets('liste les agences avec rôle, adresse et statuts', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Mes agences'), findsOneWidget);
      expect(_tile('Agence du Port'), findsOneWidget);
      expect(find.text('Boissy Immobilier'), findsOneWidget);
      expect(find.text('SCI Les Acacias'), findsOneWidget);
      expect(find.text('Carrières Gestion'), findsOneWidget);
      expect(find.text('Titulaire'), findsNWidgets(2));
      expect(find.text('Administrateur'), findsOneWidget);
      expect(find.text('Gestionnaire'), findsOneWidget);
      expect(
        find.text('12 quai des Chartrons, 33000 Bordeaux'),
        findsOneWidget,
      );
      expect(find.text('Adresse non renseignée'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Bailleur individuel'), findsOneWidget);
      expect(find.text('Rechercher une agence…'), findsOneWidget);
      expect(find.text('Toutes'), findsOneWidget);
    });

    testWidgets('aucune suspension ni désactivation inventée', (tester) async {
      await _pump(tester);
      expect(find.textContaining('ientôt'), findsNothing);
      expect(find.text('Suspendue'), findsNothing);
      expect(find.text('Masquée'), findsNothing);
    });

    testWidgets('chargement : squelette puis liste', (tester) async {
      final gate = Completer<Object?>();
      var calls = 0;
      await _pump(
        tester,
        settle: false,
        backend: AgenciesBackend(
          onCall: (call) =>
              _isProfiles(call) && ++calls == 2 ? gate.future : null,
        ),
      );
      expect(find.byType(Skeleton), findsOneWidget);
      expect(_tile('Agence du Port'), findsNothing);
      gate.complete(null);
      await tester.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
    });

    testWidgets('échec puis reprise', (tester) async {
      var calls = 0;
      await _pump(
        tester,
        backend: AgenciesBackend(
          onCall: (call) =>
              _isProfiles(call) && ++calls == 2 ? networkFailure() : null,
        ),
      );
      expect(
        find.text('Connexion impossible. Vérifiez votre réseau et réessayez.'),
        findsOneWidget,
      );
      expect(_tile('Agence du Port'), findsNothing);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(_tile('Agence du Port'), findsOneWidget);
    });

    testWidgets('aucune organisation : état vide explicite', (tester) async {
      await _pump(
        tester,
        active: null,
        backend: AgenciesBackend(
          onCall: (call) => _isProfiles(call)
              ? {
                  'data': [
                    {
                      'space': 'tenant',
                      'label': 'Locataire',
                      'meta': {'leases': 1},
                    },
                  ],
                }
              : null,
        ),
      );
      expect(find.text('Aucune agence trouvée'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou le filtre de visibilité.'),
        findsOneWidget,
      );
    });

    for (final (label, size, scale) in [
      ('320 px', const Size(320, 700), 1.0),
      ('200 % de texte', const Size(375, 900), 2.0),
    ]) {
      testWidgets('aucun débordement à $label', (tester) async {
        await _pump(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(_tile('Agence du Port'), findsOneWidget);
      });
    }
  });

  group('Recherche et filtre', () {
    testWidgets('titre et recherche restent hors du défilement', (
      tester,
    ) async {
      await _pump(tester);
      for (final fixed in [find.text('Mes agences'), find.byType(TextField)]) {
        expect(
          find.ancestor(of: fixed, matching: find.byType(ListView)),
          findsNothing,
        );
      }
    });

    testWidgets('la recherche réduit la liste puis affiche le vide', (
      tester,
    ) async {
      await _pump(tester);
      await tester.enterText(find.byType(TextField), 'boissy');
      await tester.pumpAndSettle();
      expect(find.text('Boissy Immobilier'), findsOneWidget);
      expect(_tile('Agence du Port'), findsNothing);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucune agence trouvée'), findsOneWidget);
    });

    testWidgets('les filtres suivent la visibilité publique du serveur', (
      tester,
    ) async {
      await _pump(tester, backend: AgenciesBackend(listed: {portId: true}));
      await tester.tap(find.text('Toutes'));
      await tester.pumpAndSettle();
      await _confirm(tester, 'Masquées');
      expect(find.text('Boissy Immobilier'), findsOneWidget);
      expect(_tile('Agence du Port'), findsNothing);
      expect(find.text('SCI Les Acacias'), findsNothing);
      await tester.tap(find.text('Masquées'));
      await tester.pumpAndSettle();
      await _confirm(tester, 'Visibles');
      expect(_tile('Agence du Port'), findsOneWidget);
      expect(find.text('Boissy Immobilier'), findsNothing);
    });

    testWidgets('visibilité illisible : erreur et nouvel essai, pas de liste '
        'trompeuse', (tester) async {
      var offline = true;
      await _pump(
        tester,
        backend: AgenciesBackend(
          onCall: (call) => offline && call.path.endsWith('/public-profile')
              ? networkFailure()
              : null,
        ),
      );
      await tester.tap(find.text('Toutes'));
      await tester.pumpAndSettle();
      await _confirm(tester, 'Masquées');
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Aucune agence trouvée'), findsNothing);
      offline = false;
      await _confirm(tester, 'Réessayer');
      expect(find.text('Boissy Immobilier'), findsOneWidget);
    });
  });

  group('Navigation', () {
    testWidgets('le plus ouvre la création', (tester) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Nouvelle agence'));
      await tester.pumpAndSettle();
      expect(
        find.text('Route : ${RouteName.agencyAgencyNew} null'),
        findsOneWidget,
      );
    });

    testWidgets(
      'le crayon n’existe que pour les titulaires et administrateurs',
      (tester) async {
        await _pump(tester);
        expect(find.byTooltip('Modifier Agence du Port'), findsOneWidget);
        expect(find.byTooltip('Modifier Boissy Immobilier'), findsOneWidget);
        expect(find.byTooltip('Modifier Carrières Gestion'), findsNothing);
      },
    );

    testWidgets('le crayon ouvre la modification de l’agence choisie', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Modifier Boissy Immobilier'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Route : ${RouteName.agencyAgencyEdit} ResourceArgs($boissyId)',
        ),
        findsOneWidget,
      );
    });

    testWidgets('au retour de la création, la liste est rechargée', (
      tester,
    ) async {
      final app = await _pump(tester);
      final before = app.calls('GET', '/me/profiles').length;
      await tester.tap(find.byTooltip('Nouvelle agence'));
      await tester.pumpAndSettle();
      app.navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(app.calls('GET', '/me/profiles').length, before + 1);
    });
  });

  group('Agence active', () {
    testWidgets('rend active une autre agence après confirmation', (
      tester,
    ) async {
      final app = await _pump(tester);
      await tester.tap(find.text('Boissy Immobilier'));
      await tester.pumpAndSettle();
      expect(
        find.text('Voulez-vous rendre active l’agence « Boissy Immobilier » ?'),
        findsOneWidget,
      );
      await _confirm(tester, 'Oui, activer');
      expect(app.profiles.active.organization, boissyId);
      expect(find.text('Agence active : Boissy Immobilier'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
    });

    testWidgets('« Non, annuler » ne change rien', (tester) async {
      final app = await _pump(tester);
      await tester.tap(find.text('Boissy Immobilier'));
      await tester.pumpAndSettle();
      await _confirm(tester, 'Non, annuler');
      expect(app.profiles.active.organization, portId);
      expect(find.textContaining('Agence active'), findsNothing);
    });

    testWidgets('l’agence déjà active : simple message', (tester) async {
      await _pump(tester);
      await tester.tap(_tile('Agence du Port'));
      await tester.pumpAndSettle();
      expect(find.text('Cette agence est déjà active'), findsOneWidget);
      expect(find.text('Confirmation'), findsNothing);
    });

    testWidgets('un bailleur individuel devient actif et ouvre son espace', (
      tester,
    ) async {
      final app = await _pump(tester);
      await tester.tap(find.text('SCI Les Acacias'));
      await tester.pumpAndSettle();
      await _confirm(tester, 'Oui, activer');
      expect(app.profiles.active.organization, acaciasId);
      expect(find.text('Route : ${RouteName.ownerHome} null'), findsOneWidget);
    });
  });

  group('Visibilité publique', () {
    testWidgets('l’œil n’existe que pour une agence modifiable', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        find.byTooltip('Visibilité publique de Agence du Port'),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Visibilité publique de SCI Les Acacias'),
        findsNothing,
      );
      expect(
        find.byTooltip('Visibilité publique de Carrières Gestion'),
        findsNothing,
      );
    });

    for (final (listed, confirm, sent) in [
      (true, 'Masquer', false),
      (false, 'Rendre visible', true),
    ]) {
      testWidgets('« $confirm » : écrit la visibilité sur le serveur', (
        tester,
      ) async {
        final app = await _pump(
          tester,
          backend: AgenciesBackend(listed: {portId: listed}),
        );
        await tester.tap(
          find.byTooltip('Visibilité publique de Agence du Port'),
        );
        await tester.pumpAndSettle();
        expect(app.writes(), isEmpty);
        await _confirm(tester, confirm);
        final put = app.writes().single;
        expect(put.method, 'PUT');
        expect(put.path, '/org/$portId/public-profile');
        expect(put.body, {
          'listed': sent,
          'show_phone': true,
          'show_email': false,
        });
      });
    }

    testWidgets('refus du serveur : message affiché', (tester) async {
      await _pump(
        tester,
        backend: AgenciesBackend(
          onCall: (call) => call.method == 'PUT'
              ? const ApiException(
                  message: 'Complétez l’identité légale.',
                  statusCode: 422,
                )
              : null,
        ),
      );
      await tester.tap(find.byTooltip('Visibilité publique de Agence du Port'));
      await tester.pumpAndSettle();
      await _confirm(tester, 'Rendre visible');
      expect(find.text('Complétez l’identité légale.'), findsOneWidget);
    });
  });
}

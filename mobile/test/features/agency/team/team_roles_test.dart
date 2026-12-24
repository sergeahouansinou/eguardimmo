import 'package:eguardimmo/features/agency/team/screens/role_form_screen.dart';
import 'package:eguardimmo/features/agency/team/screens/roles_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'team_harness.dart';

const _rolesPath = '/org/$organization/roles';

Future<FakeApiClient> _roles(
  WidgetTester tester, {
  TeamBackend? backend,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) => pumpTeam(
  tester,
  backend ?? TeamBackend(),
  screen: const RolesScreen(),
  size: size,
  textScale: textScale,
);

Future<FakeApiClient> _form(
  WidgetTester tester, {
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => pumpTeam(
  tester,
  TeamBackend(),
  screen: const RoleFormScreen(),
  size: size,
  textScale: textScale,
);

List<RecordedCall> _writes(FakeApiClient api) => [
  for (final call in api.calls)
    if (call.method != 'GET') call,
];

void main() {
  group('AgRoles (170)', () {
    testWidgets('liste les rôles système avec leur nombre d’accès', (
      tester,
    ) async {
      final api = await _roles(tester);
      expect(find.text('Gestion des rôles'), findsOneWidget);
      expect(find.text('Rôles système'), findsOneWidget);
      expect(find.text('Titulaire'), findsOneWidget);
      expect(find.text('Administrateur'), findsOneWidget);
      expect(find.text('Gestionnaire'), findsOneWidget);
      expect(find.text('Comptable'), findsOneWidget);
      expect(find.text('Système'), findsNWidgets(4));
      expect(find.text('66 accès'), findsNWidgets(2));
      expect(find.text('41 accès'), findsNWidgets(2));
      expect(
        callsOf(api, 'GET').map((call) => call.path),
        contains(_rolesPath),
      );
    });

    testWidgets('l’état vide des rôles personnalisés est fidèle', (
      tester,
    ) async {
      await _roles(tester);
      expect(find.text('Rôles personnalisés'), findsOneWidget);
      expect(find.text('Aucun rôle personnalisé'), findsOneWidget);
      expect(
        find.text('Créez un rôle avec des accès sur mesure.'),
        findsOneWidget,
      );
    });

    testWidgets('l’œil ouvre les accès réels du rôle', (tester) async {
      await _roles(tester);
      await tester.tap(find.byTooltip('Voir les accès du rôle Gestionnaire'));
      await tester.pumpAndSettle();
      expect(find.text('Accès du rôle'), findsOneWidget);
      expect(find.text('Gestionnaire · 41 accès'), findsOneWidget);
      expect(find.text('Mandats et parties'), findsOneWidget);
      expect(find.text('Lecture'), findsWidgets);
    });

    testWidgets('le bouton plus ouvre la création d’un rôle', (tester) async {
      await _roles(tester);
      await tester.tap(find.byTooltip('Nouveau rôle'));
      await tester.pumpAndSettle();
      expect(find.text('Créer le rôle'), findsOneWidget);
    });

    testWidgets('un comptable ne peut pas créer de rôle', (tester) async {
      await _roles(
        tester,
        backend: TeamBackend(roles: 'team/roles_accountant'),
      );
      expect(find.text('Titulaire'), findsOneWidget);
      expect(find.byTooltip('Nouveau rôle'), findsNothing);
    });

    testWidgets('un échec de chargement de la matrice propose de réessayer', (
      tester,
    ) async {
      final overrides = <String, Object?>{'GET $_rolesPath': networkFailure()};
      await _roles(tester, backend: TeamBackend(overrides: overrides));
      expect(find.text('Réessayer'), findsOneWidget);
      overrides.clear();
      await tapText(tester, 'Réessayer');
      expect(find.text('66 accès'), findsNWidgets(2));
    });

    testWidgets('tient à 320 px et à 200 % de texte', (tester) async {
      await _roles(tester, size: const Size(320, 1800), textScale: 2);
      expect(find.text('Titulaire'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('AgRoleForm (171)', () {
    testWidgets('montre champs, préréglages et groupes de droits', (
      tester,
    ) async {
      await _form(tester);
      expect(find.text('Nouveau rôle'), findsOneWidget);
      expect(find.text('Ex : Assistant de gestion'), findsOneWidget);
      expect(find.text('Partir des droits de'), findsOneWidget);
      expect(find.text('Aucun'), findsOneWidget);
      expect(find.text('Gestionnaire'), findsOneWidget);
      expect(find.text('Comptable'), findsOneWidget);
      expect(find.text('0 accès'), findsOneWidget);
      expect(find.text('Mandats et parties'), findsOneWidget);
      expect(find.text('Droits par module'), findsOneWidget);
    });

    testWidgets('le nom est obligatoire', (tester) async {
      final api = await _form(tester);
      await tapText(tester, 'Créer le rôle');
      expect(find.text('Le nom du rôle est obligatoire.'), findsOneWidget);
      expect(_writes(api), isEmpty);
    });

    testWidgets('au moins un accès est exigé', (tester) async {
      final api = await _form(tester);
      await tester.enterText(find.byType(TextField).first, 'Assistant');
      await tapText(tester, 'Créer le rôle');
      expect(
        find.text('Accordez au moins un accès à ce rôle.'),
        findsOneWidget,
      );
      expect(_writes(api), isEmpty);
    });

    testWidgets('un préréglage reprend les accès du rôle serveur', (
      tester,
    ) async {
      await _form(tester);
      await tapText(tester, 'Gestionnaire');
      expect(find.text('41 accès'), findsOneWidget);
      await tapText(tester, 'Aucun');
      expect(find.text('0 accès'), findsOneWidget);
    });

    testWidgets('cocher Lire et Modifier met à jour le compteur', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _form(tester);
      await tester.tap(find.bySemanticsLabel('Lire : Mandats'));
      await tester.pumpAndSettle();
      expect(find.text('1 accès'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Modifier : Mandats'));
      await tester.pumpAndSettle();
      expect(find.text('1 accès'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Lire : Mandats'));
      await tester.pumpAndSettle();
      expect(find.text('0 accès'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('l’enregistrement dit honnêtement la limite du serveur', (
      tester,
    ) async {
      final api = await _form(tester);
      await tester.enterText(find.byType(TextField).first, 'Assistant');
      await tapText(tester, 'Gestionnaire');
      await tapText(tester, 'Créer le rôle');
      expect(find.text(unsupportedRole), findsWidgets);
      expect(find.textContaining('Rôle créé'), findsNothing);
      expect(_writes(api), isEmpty);
    });

    testWidgets('tient à 320 px et à 200 % de texte', (tester) async {
      await _form(tester, size: const Size(320, 2400), textScale: 2);
      expect(find.text('Mandats et parties'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

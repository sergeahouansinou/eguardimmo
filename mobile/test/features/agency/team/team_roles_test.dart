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

    testWidgets('l’œil ouvre les accès réels du rôle', (tester) async {
      await _roles(tester);
      await tester.tap(find.byTooltip('Voir les accès du rôle Gestionnaire'));
      await tester.pumpAndSettle();
      expect(find.text('Accès du rôle'), findsOneWidget);
      expect(find.text('Gestionnaire · 41 accès'), findsOneWidget);
      expect(find.text('Mandats et parties'), findsOneWidget);
      expect(find.text('Lecture'), findsWidgets);
    });

    testWidgets('aucune création de rôle proposée : le serveur n’en a pas', (
      tester,
    ) async {
      await _roles(tester);
      expect(find.byTooltip('Nouveau rôle'), findsNothing);
      expect(find.text('Rôles personnalisés'), findsNothing);
      expect(find.textContaining('Créez un rôle'), findsNothing);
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
}

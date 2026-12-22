import 'package:eguardimmo/features/agency/team/screens/member_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'team_harness.dart';

Finder _field(int index) => find
    .descendant(of: find.byType(BottomSheet), matching: find.byType(TextField))
    .at(index);

Future<FakeApiClient> _open(
  WidgetTester tester, {
  TeamBackend? backend,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) async {
  final api = await pumpTeam(
    tester,
    backend ?? TeamBackend(),
    screen: const MemberDetailScreen(memberId: ownerId),
    size: size,
    textScale: textScale,
  );
  await tapText(tester, 'Modifier mon profil');
  return api;
}

void main() {
  testWidgets('mon profil envoie les quatre champs', (tester) async {
    final api = await _open(tester);
    expect(find.text('Mon profil dans l’agence'), findsOneWidget);
    expect(tester.widget<TextField>(_field(0)).controller?.text, 'Awa');
    expect(tester.widget<TextField>(_field(2)).controller?.text, 'Directrice');
    await tester.enterText(_field(1), 'Diallo-Kone');
    await tester.enterText(_field(2), 'Cheffe d\'agence');
    await tapText(tester, 'Aucune');
    await tapText(tester, 'Enregistrer');
    final patch = callsOf(api, 'PATCH').single;
    expect(patch.path, '/org/$organization/profile');
    expect(patch.body, {
      'first_name': 'Awa',
      'last_name': 'Diallo-Kone',
      'civility': null,
      'job_title': 'Cheffe d\'agence',
    });
    expect(find.text('Profil enregistré'), findsOneWidget);
    expect(find.text('Awa Diallo-Kone (vous)'), findsOneWidget);
  });

  testWidgets('la civilité et le poste choisis partent tels quels', (
    tester,
  ) async {
    final api = await _open(tester);
    await tapText(tester, 'M.');
    await tester.enterText(_field(2), '');
    await tapText(tester, 'Enregistrer');
    expect(callsOf(api, 'PATCH').single.body, {
      'first_name': 'Awa',
      'last_name': 'Diallo',
      'civility': 'mr',
      'job_title': null,
    });
  });

  testWidgets('un nom vide est refusé sans appel serveur', (tester) async {
    final api = await _open(tester);
    await tester.enterText(_field(0), '   ');
    await tapText(tester, 'Enregistrer');
    expect(find.text('Ce champ est obligatoire.'), findsOneWidget);
    expect(callsOf(api, 'PATCH'), isEmpty);
  });

  testWidgets('un refus du serveur reste affiché dans la feuille', (
    tester,
  ) async {
    final backend = TeamBackend(
      overrides: {
        'PATCH /org/$organization/profile': apiProblem(
          'team/problem_role_forbidden',
          status: 403,
        ),
      },
    );
    await _open(tester, backend: backend);
    await tapText(tester, 'Enregistrer');
    expect(find.text('Mon profil dans l’agence'), findsOneWidget);
    expect(find.text('Profil enregistré'), findsNothing);
  });

  testWidgets('la feuille de profil tient à 320 px et 200 % de texte', (
    tester,
  ) async {
    await _open(tester, size: const Size(320, 2400), textScale: 2);
    expect(find.text('Mon profil dans l’agence'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

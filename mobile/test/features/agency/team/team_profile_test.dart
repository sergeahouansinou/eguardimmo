import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'team_harness.dart';

Finder _field(int index) => find
    .descendant(of: find.byType(AppSheet), matching: find.byType(TextFormField))
    .at(index);

void main() {
  testWidgets('mon profil envoie les quatre champs', (tester) async {
    final api = await pumpTeam(tester, TeamBackend());
    expect(find.textContaining('Mme Awa Diallo · Directrice'), findsOneWidget);
    await tapText(tester, 'Mon profil dans l’agence');
    expect(tester.widget<TextFormField>(_field(0)).controller?.text, 'Awa');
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
    expect(find.byType(AppSheet), findsNothing);
    expect(find.text('Profil enregistré.'), findsOneWidget);
    expect(
      find.textContaining('Awa Diallo-Kone · Cheffe d\'agence'),
      findsOneWidget,
    );
  });

  testWidgets('la civilité et le poste choisis partent tels quels', (
    tester,
  ) async {
    final api = await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Mon profil dans l’agence');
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
    final api = await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Mon profil dans l’agence');
    await tester.enterText(_field(0), '   ');
    await tapText(tester, 'Enregistrer');
    expect(find.text('Ce champ est obligatoire.'), findsOneWidget);
    expect(callsOf(api, 'PATCH'), isEmpty);
  });

  testWidgets('la feuille de profil tient à 320 px sans débordement', (
    tester,
  ) async {
    await pumpTeam(
      tester,
      TeamBackend(),
      size: const Size(320, 1800),
      textScale: 1.3,
    );
    await tapText(tester, 'Mon profil dans l’agence');
    expect(find.byType(AppSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

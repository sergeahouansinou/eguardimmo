import 'package:eguardimmo/core/widgets/register_row.dart';
import 'package:eguardimmo/core/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'team_harness.dart';

void main() {
  testWidgets('la matrice traduit domaines et niveaux, rôle courant en tête', (
    tester,
  ) async {
    final api = await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Rôles et droits');
    expect(find.text('Votre rôle : Titulaire.'), findsOneWidget);
    expect(find.text('Titulaire · vous'), findsOneWidget);
    expect(find.text('Équipe et rôles'), findsNWidgets(2));
    expect(find.text('Écriture'), findsWidgets);
    expect(
      callsOf(api, 'GET').map((call) => call.path),
      contains('/org/$organization/roles'),
    );
  });

  testWidgets('choisir un autre rôle affiche ses niveaux', (tester) async {
    await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Rôles et droits');
    Finder teamLevel() => find.descendant(
      of: find
          .ancestor(
            of: find.text('Équipe et rôles').last,
            matching: find.byType(RegisterRow),
          )
          .first,
      matching: find.byType(StatusPill),
    );
    expect(tester.widget<StatusPill>(teamLevel()).label, 'Écriture');
    await tapText(tester, 'Comptable');
    expect(tester.widget<StatusPill>(teamLevel()).label, 'Lecture');
    expect(
      find.text('Suit la comptabilité, les loyers et les rapports.'),
      findsOneWidget,
    );
  });

  testWidgets('une clé de domaine inconnue s’affiche telle quelle', (
    tester,
  ) async {
    final backend = TeamBackend(roles: 'team/roles_unknown_key');
    await pumpTeam(tester, backend);
    await tapText(tester, 'Rôles et droits');
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('cle_inconnue_du_futur'),
      400,
      scrollable: list,
    );
    expect(find.text('cle_inconnue_du_futur'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('les niveaux avec double authentification sont nommés', (
    tester,
  ) async {
    await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Rôles et droits');
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Envoi des diffusions'),
      400,
      scrollable: list,
    );
    expect(find.text('Écriture avec double authentification'), findsWidgets);
  });

  testWidgets('un échec de la matrice propose de réessayer', (tester) async {
    final backend = TeamBackend(
      overrides: {'GET /org/$organization/roles': networkFailure()},
    );
    await pumpTeam(tester, backend);
    await tapText(tester, 'Rôles et droits');
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('la matrice tient à 320 px sans débordement', (tester) async {
    await pumpTeam(
      tester,
      TeamBackend(),
      size: const Size(320, 1800),
      textScale: 1.3,
    );
    await tapText(tester, 'Rôles et droits');
    expect(find.text('Votre rôle : Titulaire.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'team_harness.dart';

Finder _field(int index) => find
    .descendant(of: find.byType(AppSheet), matching: find.byType(TextFormField))
    .at(index);

Future<void> _fill(WidgetTester tester) async {
  await tapText(tester, 'Inviter un membre');
  await tester.enterText(_field(0), '  Aminata.Sow@Example.com ');
  await tester.enterText(_field(1), 'Aminata');
  await tester.enterText(_field(2), 'Sow');
  await tapText(tester, 'Comptable');
  await tester.enterText(_field(3), 'Voici votre accès');
}

Future<void> _submit(WidgetTester tester) async {
  await tapText(tester, 'Envoyer l’invitation');
}

void main() {
  testWidgets('l’invitation envoie le corps exact et ajoute le membre', (
    tester,
  ) async {
    final api = await pumpTeam(tester, TeamBackend());
    await _fill(tester);
    await _submit(tester);
    final post = callsOf(api, 'POST').single;
    expect(post.path, membersPath);
    expect(post.body, {
      'email': 'aminata.sow@example.com',
      'first_name': 'Aminata',
      'last_name': 'Sow',
      'role': 'accountant',
      'scope': {'type': 'all'},
      'message': 'Voici votre accès',
    });
    expect(find.byType(AppSheet), findsNothing);
    expect(find.text('Invitation envoyée.'), findsOneWidget);
    expect(find.text('Aminata Sow'), findsOneWidget);
  });

  testWidgets(
    'sans message ni choix de rôle, le rôle Gestionnaire est envoyé',
    (tester) async {
      final api = await pumpTeam(tester, TeamBackend());
      await tapText(tester, 'Inviter un membre');
      await tester.enterText(_field(0), 'sow@example.com');
      await tester.enterText(_field(1), 'Aminata');
      await tester.enterText(_field(2), 'Sow');
      await _submit(tester);
      expect(callsOf(api, 'POST').single.body, {
        'email': 'sow@example.com',
        'first_name': 'Aminata',
        'last_name': 'Sow',
        'role': 'manager',
        'scope': {'type': 'all'},
      });
    },
  );

  testWidgets('le titulaire n’est pas proposé comme rôle', (tester) async {
    await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Inviter un membre');
    final sheet = find.byType(AppSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Titulaire')),
      findsNothing,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Administrateur')),
      findsOneWidget,
    );
  });

  testWidgets('une saisie invalide est refusée sans appel serveur', (
    tester,
  ) async {
    final api = await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Inviter un membre');
    await tester.enterText(_field(0), 'pas-un-email');
    await _submit(tester);
    expect(find.text('Saisissez une adresse e-mail valide.'), findsOneWidget);
    expect(find.text('Ce champ est obligatoire.'), findsNWidgets(2));
    expect(callsOf(api, 'POST'), isEmpty);
  });

  testWidgets('le quota de sièges explique la formule sans promettre de date', (
    tester,
  ) async {
    final backend = TeamBackend(
      overrides: {
        'POST $membersPath': apiProblem(
          'team/problem_plan_quota_reached',
          status: 409,
        ),
      },
    );
    await pumpTeam(tester, backend);
    await _fill(tester);
    await _submit(tester);
    expect(find.byType(AppSheet), findsOneWidget);
    expect(
      find.textContaining('Tous les sièges de votre formule sont utilisés'),
      findsOneWidget,
    );
    expect(find.textContaining('bientôt'), findsNothing);
  });

  testWidgets('une personne déjà membre affiche le message du serveur', (
    tester,
  ) async {
    final backend = TeamBackend(
      overrides: {
        'POST $membersPath': apiProblem(
          'team/problem_already_member',
          status: 409,
        ),
      },
    );
    await pumpTeam(tester, backend);
    await _fill(tester);
    await _submit(tester);
    expect(
      find.text('Cette personne fait déjà partie de l\'organisation.'),
      findsOneWidget,
    );
  });

  testWidgets('une erreur de validation s’affiche sous le champ', (
    tester,
  ) async {
    final backend = TeamBackend(
      overrides: {
        'POST $membersPath': apiProblem(
          'team/problem_validation_email',
          status: 422,
        ),
      },
    );
    await pumpTeam(tester, backend);
    await _fill(tester);
    await _submit(tester);
    expect(
      find.text('Le champ email doit être une adresse e-mail valide.'),
      findsOneWidget,
    );
  });

  testWidgets('la feuille d’invitation tient à 320 px sans débordement', (
    tester,
  ) async {
    await pumpTeam(
      tester,
      TeamBackend(),
      size: const Size(320, 1800),
      textScale: 1.3,
    );
    await tapText(tester, 'Inviter un membre');
    expect(find.byType(AppSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

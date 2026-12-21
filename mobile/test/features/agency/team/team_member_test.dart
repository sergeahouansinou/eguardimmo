import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:eguardimmo/features/agency/team/screens/member_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'team_harness.dart';

String _path(String id, [String suffix = '']) => '$membersPath/$id$suffix';

Future<void> _confirm(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(AppSheet), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('le détail montre toutes les informations du membre', (
    tester,
  ) async {
    await pumpTeam(tester, TeamBackend());
    await openMember(tester, 'Moussa');
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.text('moussa.traore@agence.bj'), findsOneWidget);
    expect(find.text('Administrateur'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
    expect(find.text('Désactivée'), findsOneWidget);
    expect(find.text('Toute l’agence'), findsOneWidget);
    expect(find.textContaining('18 déc. 2026 à '), findsOneWidget);
    expect(find.text('5 nov. 2026'), findsOneWidget);
  });

  testWidgets('le changement de rôle envoie le rôle choisi', (tester) async {
    final api = await pumpTeam(tester, TeamBackend());
    await openMember(tester, 'Moussa');
    await tapText(tester, 'Changer le rôle');
    await tapText(tester, 'Gestionnaire');
    await tapText(tester, 'Enregistrer');
    final patch = callsOf(api, 'PATCH').single;
    expect(patch.path, _path(adminId));
    expect(patch.body, {'role': 'manager'});
    expect(find.byType(AppSheet), findsNothing);
    expect(find.text('Gestionnaire'), findsOneWidget);
    expect(find.text('Rôle modifié.'), findsOneWidget);
  });

  testWidgets(
    'le dernier administrateur : le message du serveur reste affiché',
    (tester) async {
      final backend = TeamBackend(
        overrides: {
          'PATCH ${_path(adminId)}': apiProblem(
            'team/problem_last_administrator',
            status: 409,
          ),
        },
      );
      await pumpTeam(tester, backend);
      await openMember(tester, 'Moussa');
      await tapText(tester, 'Changer le rôle');
      await tapText(tester, 'Comptable');
      await tapText(tester, 'Enregistrer');
      expect(find.byType(AppSheet), findsOneWidget);
      expect(
        find.text(
          'Il doit rester au moins un administrateur dans l\'organisation.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('la suppression est confirmée puis retire le membre', (
    tester,
  ) async {
    final api = await pumpTeam(tester, TeamBackend());
    await openMember(tester, 'Koffi');
    await tapText(tester, 'Supprimer le membre');
    expect(find.textContaining('perd immédiatement l’accès'), findsOneWidget);
    expect(callsOf(api, 'DELETE'), isEmpty);
    await _confirm(tester, 'Supprimer');
    expect(callsOf(api, 'DELETE').single.path, _path(disabledId));
    expect(find.text('Équipe et rôles'), findsOneWidget);
    expect(find.text('Koffi Mensah'), findsNothing);
    expect(find.text('Moussa Traoré'), findsOneWidget);
  });

  testWidgets('renoncer à la suppression n’appelle pas le serveur', (
    tester,
  ) async {
    final api = await pumpTeam(tester, TeamBackend());
    await openMember(tester, 'Koffi');
    await tapText(tester, 'Supprimer le membre');
    await _confirm(tester, 'Conserver');
    expect(callsOf(api, 'DELETE'), isEmpty);
    expect(find.text('Koffi Mensah'), findsOneWidget);
  });

  testWidgets('supprimer le titulaire refusé : 409 affiché', (tester) async {
    final backend = TeamBackend(
      overrides: {
        'DELETE ${_path(disabledId)}': apiProblem(
          'team/problem_owner_immutable',
          status: 409,
        ),
      },
    );
    await pumpTeam(tester, backend);
    await openMember(tester, 'Koffi');
    await tapText(tester, 'Supprimer le membre');
    await _confirm(tester, 'Supprimer');
    expect(
      find.text('Le titulaire de l\'organisation ne peut pas être modifié.'),
      findsOneWidget,
    );
    expect(find.text('Koffi Mensah'), findsOneWidget);
  });

  testWidgets('le renvoi d’invitation réussit puis la limite 429 s’affiche', (
    tester,
  ) async {
    final backend = TeamBackend(overrides: {});
    final api = await pumpTeam(tester, backend);
    await openMember(tester, 'Fatou');
    expect(find.text('Renvoyer l’invitation'), findsOneWidget);
    expect(find.text('Désactiver l’accès'), findsNothing);
    await tapText(tester, 'Renvoyer l’invitation');
    expect(callsOf(api, 'POST').single.path, _path(invitedId, '/invitation'));
    expect(find.text('Invitation renvoyée.'), findsOneWidget);
    backend.overrides.addAll({
      'POST ${_path(invitedId, '/invitation')}': apiProblem(
        'team/problem_resend_too_soon',
        status: 429,
      ),
    });
    await tapText(tester, 'Renvoyer l’invitation');
    expect(
      find.text(
        'Une invitation vient d\'être envoyée. Patientez avant de la renvoyer. '
        'Réessayez dans 45 s.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'désactiver demande confirmation puis réactiver rétablit l’accès',
    (tester) async {
      final api = await pumpTeam(tester, TeamBackend());
      await openMember(tester, 'Moussa');
      await tapText(tester, 'Désactiver l’accès');
      expect(
        find.textContaining('ne pourra plus se connecter'),
        findsOneWidget,
      );
      await _confirm(tester, 'Désactiver');
      expect(callsOf(api, 'POST').single.path, _path(adminId, '/deactivation'));
      expect(find.text('Désactivé'), findsOneWidget);
      await tapText(tester, 'Réactiver l’accès');
      expect(
        callsOf(api, 'DELETE').single.path,
        _path(adminId, '/deactivation'),
      );
      expect(find.text('Actif'), findsOneWidget);
    },
  );

  testWidgets('aucune action de gestion sur soi-même ni sur le titulaire', (
    tester,
  ) async {
    await pumpTeam(tester, TeamBackend());
    await tester.tap(find.text('Awa Diallo (vous)'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier mon profil'), findsOneWidget);
    expect(find.text('Changer le rôle'), findsNothing);
    expect(find.text('Supprimer le membre'), findsNothing);
    expect(find.text('Directrice'), findsOneWidget);
  });

  testWidgets('un refus role_forbidden affiche le message du serveur', (
    tester,
  ) async {
    final backend = TeamBackend(
      overrides: {
        'DELETE ${_path(disabledId)}': apiProblem(
          'team/problem_role_forbidden',
          status: 403,
        ),
      },
    );
    await pumpTeam(tester, backend);
    await openMember(tester, 'Koffi');
    await tapText(tester, 'Supprimer le membre');
    await _confirm(tester, 'Supprimer');
    expect(find.text('Votre rôle ne permet pas cette action.'), findsOneWidget);
  });

  testWidgets('un membre absent de la liste est « introuvable »', (
    tester,
  ) async {
    await pumpTeam(
      tester,
      TeamBackend(),
      screen: const MemberDetailScreen(
        memberId: '0198a000-0000-7000-8000-0000000000ff',
      ),
    );
    expect(find.text('Membre introuvable'), findsOneWidget);
  });

  testWidgets('le détail tient à 320 px sans débordement', (tester) async {
    await pumpTeam(
      tester,
      TeamBackend(),
      size: const Size(320, 1800),
      textScale: 1.3,
      screen: const MemberDetailScreen(memberId: adminId),
    );
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.text('Supprimer le membre'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

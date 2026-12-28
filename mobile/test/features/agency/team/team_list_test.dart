import 'package:eguardimmo/features/agency/team/screens/team_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'team_harness.dart';

String _path(String id, [String suffix = '']) => '$membersPath/$id$suffix';

void main() {
  testWidgets('les collaborateurs actifs montrent rôle, e-mail et places', (
    tester,
  ) async {
    final api = await pumpTeam(tester, TeamBackend());
    expect(find.text('Collaborateurs'), findsWidgets);
    expect(find.text('Awa Diallo · vous'), findsOneWidget);
    expect(find.text('awa@agence.bj'), findsOneWidget);
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.text('Titulaire'), findsOneWidget);
    expect(find.text('Administrateur'), findsOneWidget);
    expect(find.text('Fatou Ndiaye'), findsNothing);
    expect(find.text('Koffi Mensah'), findsNothing);
    expect(find.text('Actifs (2)'), findsOneWidget);
    expect(
      find.textContaining(
        'Votre formule : 2 collaborateurs actifs sur 5, 1 invitation en '
        'attente, 1 accès désactivé (compté dans les places). '
        '1 place disponible.',
      ),
      findsOneWidget,
    );
    expect(
      callsOf(api, 'GET').map((call) => call.path),
      containsAll([membersPath, '/org/$organization/roles']),
    );
  });

  testWidgets('le filtre bascule vers les collaborateurs inactifs', (
    tester,
  ) async {
    await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Actifs (2)');
    await tapText(tester, 'Inactifs (1)');
    expect(find.text('Koffi Mensah'), findsOneWidget);
    expect(find.text('accès désactivé'), findsOneWidget);
    expect(find.text('Moussa Traoré'), findsNothing);
    expect(find.text('Réactiver'), findsOneWidget);
  });

  testWidgets('aucun collaborateur inactif : état vide dit', (tester) async {
    final backend = TeamBackend();
    await pumpTeam(tester, backend);
    backend.members.removeWhere((member) => member['status'] == 'disabled');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    await tapText(tester, 'Actifs (2)');
    await tapText(tester, 'Inactifs (0)');
    expect(find.text('Aucun collaborateur'), findsOneWidget);
    expect(
      find.text('Aucun collaborateur inactif pour le moment.'),
      findsOneWidget,
    );
  });

  testWidgets('l’onglet Invitations liste les invitations en attente', (
    tester,
  ) async {
    await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Invitations');
    expect(find.text('fatou@example.com'), findsOneWidget);
    expect(find.text('Fatou Ndiaye · Gestionnaire'), findsOneWidget);
    expect(find.text('En attente'), findsOneWidget);
    expect(
      find.text('Envoyée le 19 déc. 2026, valable jusqu’au 26 déc. 2026'),
      findsOneWidget,
    );
    expect(find.byTooltip('Inviter par e-mail'), findsOneWidget);
    expect(find.text('Renvoyer'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
    expect(find.text('Toutes les invitations'), findsOneWidget);
  });

  testWidgets('l’onglet Rôles montre les quatre rôles et leurs accès', (
    tester,
  ) async {
    await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Rôles');
    expect(find.text('Titulaire'), findsOneWidget);
    expect(find.text('Gestionnaire'), findsOneWidget);
    expect(find.text('Comptable'), findsOneWidget);
    expect(find.text('66 accès'), findsNWidgets(2));
    expect(find.text('41 accès'), findsNWidgets(2));
    expect(find.text('Gérer les rôles et leurs accès'), findsOneWidget);
  });

  testWidgets('Gérer les rôles ouvre l’écran des rôles', (tester) async {
    await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Rôles');
    await tapText(tester, 'Gérer les rôles et leurs accès');
    expect(find.text('Gestion des rôles'), findsOneWidget);
  });

  testWidgets('le bouton d’ajout ouvre le nouveau collaborateur', (
    tester,
  ) async {
    await pumpTeam(tester, TeamBackend());
    await tester.tap(find.byTooltip('Nouveau collaborateur'));
    await tester.pumpAndSettle();
    expect(find.text('Identité et rôle'), findsOneWidget);
  });

  testWidgets('toucher un collaborateur ouvre sa fiche', (tester) async {
    await pumpTeam(tester, TeamBackend());
    await openMember(tester, 'Moussa');
    expect(find.text('Collaborateur'), findsOneWidget);
    expect(find.text('moussa.traore@agence.bj'), findsOneWidget);
  });

  testWidgets('le rôle se change depuis la pastille de la liste', (
    tester,
  ) async {
    final api = await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Administrateur');
    expect(find.text('Sélectionner un rôle'), findsOneWidget);
    await tapText(tester, 'Gestionnaire');
    final patch = callsOf(api, 'PATCH').single;
    expect(patch.path, _path(adminId));
    expect(patch.body, {'role': 'manager'});
    expect(find.text('Rôle modifié : Gestionnaire'), findsOneWidget);
    expect(find.text('Administrateur'), findsNothing);
  });

  testWidgets('retirer un collaborateur demande confirmation puis l’ôte', (
    tester,
  ) async {
    final api = await pumpTeam(tester, TeamBackend());
    await tester.tap(find.byTooltip('Retirer Moussa Traoré'));
    await tester.pumpAndSettle();
    expect(find.text('Attention'), findsOneWidget);
    await tapText(tester, 'Non, annuler');
    expect(callsOf(api, 'DELETE'), isEmpty);
    await tester.tap(find.byTooltip('Retirer Moussa Traoré'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Oui, continuer');
    expect(callsOf(api, 'DELETE').single.path, _path(adminId));
    expect(find.text('Collaborateur retiré de l’agence'), findsOneWidget);
    expect(find.text('Moussa Traoré'), findsNothing);
  });

  testWidgets('un refus du serveur reste affiché sans faux succès', (
    tester,
  ) async {
    final backend = TeamBackend(
      overrides: {
        'DELETE ${_path(adminId)}': apiProblem(
          'team/problem_last_administrator',
          status: 409,
        ),
      },
    );
    await pumpTeam(tester, backend);
    await tester.tap(find.byTooltip('Retirer Moussa Traoré'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Oui, continuer');
    expect(
      find.text(
        'Il doit rester au moins un administrateur dans l\'organisation.',
      ),
      findsOneWidget,
    );
    expect(find.text('Collaborateur retiré de l’agence'), findsNothing);
    expect(find.text('Moussa Traoré'), findsOneWidget);
  });

  testWidgets('réactiver un collaborateur inactif', (tester) async {
    final api = await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Actifs (2)');
    await tapText(tester, 'Inactifs (1)');
    await tapText(tester, 'Réactiver');
    expect(
      callsOf(api, 'DELETE').single.path,
      _path(disabledId, '/deactivation'),
    );
    expect(find.text('Collaborateur réactivé'), findsOneWidget);
  });

  testWidgets('un échec de chargement propose de réessayer', (tester) async {
    final overrides = <String, Object?>{'GET $membersPath': networkFailure()};
    final backend = TeamBackend(overrides: overrides);
    final api = await pumpTeam(tester, backend);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Moussa Traoré'), findsNothing);
    overrides.clear();
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(callsOf(api, 'GET').where((c) => c.path == membersPath).length, 2);
  });

  testWidgets('un comptable ne voit aucune action d’écriture', (tester) async {
    await pumpTeam(tester, TeamBackend(roles: 'team/roles_accountant'));
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.byTooltip('Nouveau collaborateur'), findsNothing);
    expect(find.byTooltip('Retirer Moussa Traoré'), findsNothing);
    await tapText(tester, 'Administrateur');
    expect(find.text('Sélectionner un rôle'), findsNothing);
    await tapText(tester, 'Invitations');
    expect(find.byTooltip('Inviter par e-mail'), findsNothing);
    expect(find.text('Renvoyer'), findsNothing);
    expect(find.text('Annuler'), findsNothing);
  });

  testWidgets('la liste tient à 320 px et à 200 % de texte', (tester) async {
    await pumpTeam(
      tester,
      TeamBackend(),
      screen: const TeamScreen(),
      size: const Size(320, 1800),
      textScale: 2,
    );
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Invitations');
    expect(tester.takeException(), isNull);
  });
}

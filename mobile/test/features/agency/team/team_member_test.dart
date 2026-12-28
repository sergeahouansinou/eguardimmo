import 'package:eguardimmo/features/agency/team/screens/member_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'team_harness.dart';

String _path(String id, [String suffix = '']) => '$membersPath/$id$suffix';

Future<FakeApiClient> _open(
  WidgetTester tester,
  String id, {
  TeamBackend? backend,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => pumpTeam(
  tester,
  backend ?? TeamBackend(),
  screen: MemberDetailScreen(memberId: id),
  size: size,
  textScale: textScale,
);

void main() {
  testWidgets('la fiche montre identité, connexion, rôle et accès', (
    tester,
  ) async {
    await _open(tester, adminId);
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.text('moussa.traore@agence.bj'), findsOneWidget);
    expect(find.text('Administrateur'), findsWidgets);
    expect(find.text('Actif'), findsOneWidget);
    expect(
      find.textContaining('Double authentification non activée.'),
      findsOneWidget,
    );
    expect(find.text('Dernière connexion'), findsOneWidget);
    expect(find.textContaining('18 déc. 2026'), findsOneWidget);
    expect(find.text('Membre depuis'), findsOneWidget);
    expect(find.text('5 nov. 2026'), findsOneWidget);
    expect(find.text('Tous les biens'), findsOneWidget);
    expect(find.text('66 / 66'), findsOneWidget);
    expect(find.text('Désactiver le collaborateur'), findsOneWidget);
    expect(find.text('Retirer de l’agence'), findsOneWidget);
  });

  testWidgets('un membre jamais connecté est dit tel quel', (tester) async {
    final backend = TeamBackend();
    backend.members[1]['last_login_at'] = null;
    await _open(tester, adminId, backend: backend);
    expect(find.text('Jamais connecté'), findsOneWidget);
  });

  testWidgets('le changement de rôle envoie le rôle choisi', (tester) async {
    final api = await _open(tester, adminId);
    await tapText(tester, 'Changer');
    await tapText(tester, 'Gestionnaire');
    final patch = callsOf(api, 'PATCH').single;
    expect(patch.path, _path(adminId));
    expect(patch.body, {'role': 'manager'});
    expect(find.text('Rôle modifié : Gestionnaire'), findsOneWidget);
    expect(find.text('41 / 66'), findsOneWidget);
  });

  testWidgets('le dernier administrateur : le refus du serveur est affiché', (
    tester,
  ) async {
    final backend = TeamBackend(
      overrides: {
        'PATCH ${_path(adminId)}': apiProblem(
          'team/problem_last_administrator',
          status: 409,
        ),
      },
    );
    await _open(tester, adminId, backend: backend);
    await tapText(tester, 'Changer');
    await tapText(tester, 'Comptable');
    expect(
      find.text(
        'Il doit rester au moins un administrateur dans l\'organisation.',
      ),
      findsOneWidget,
    );
    expect(find.text('Rôle modifié : Comptable'), findsNothing);
    expect(find.text('66 / 66'), findsOneWidget);
  });

  testWidgets('désactiver est confirmé puis envoyé', (tester) async {
    final api = await _open(tester, adminId);
    await tapText(tester, 'Désactiver le collaborateur');
    expect(
      find.textContaining('n’aura plus accès à l’espace de l’agence'),
      findsOneWidget,
    );
    await tapText(tester, 'Désactiver');
    expect(callsOf(api, 'POST').single.path, _path(adminId, '/deactivation'));
    expect(find.text('Collaborateur désactivé'), findsOneWidget);
    expect(find.text('Désactivé'), findsOneWidget);
    expect(find.text('Réactiver le collaborateur'), findsOneWidget);
  });

  testWidgets('réactiver un collaborateur désactivé', (tester) async {
    final api = await _open(tester, disabledId);
    expect(find.text('Désactivé'), findsOneWidget);
    await tapText(tester, 'Réactiver le collaborateur');
    expect(
      callsOf(api, 'DELETE').single.path,
      _path(disabledId, '/deactivation'),
    );
    expect(find.text('Collaborateur réactivé'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
  });

  testWidgets('retirer de l’agence confirme puis affiche le retrait', (
    tester,
  ) async {
    final api = await _open(tester, adminId);
    await tapText(tester, 'Retirer de l’agence');
    expect(find.text('Attention'), findsOneWidget);
    await tapText(tester, 'Oui, continuer');
    expect(callsOf(api, 'DELETE').single.path, _path(adminId));
    expect(find.text('Collaborateur retiré'), findsOneWidget);
    expect(
      find.text('Moussa Traoré n’a plus accès à l’agence.'),
      findsOneWidget,
    );
    expect(find.text('Retour aux collaborateurs'), findsOneWidget);
  });

  testWidgets('une invitation en attente se renvoie ou s’annule', (
    tester,
  ) async {
    final api = await _open(tester, invitedId);
    expect(find.text('Invité'), findsOneWidget);
    expect(find.text('Invitation envoyée'), findsOneWidget);
    expect(find.text('Changer'), findsNothing);
    await tapText(tester, 'Renvoyer l’invitation');
    await tapText(tester, 'Oui, renvoyer');
    expect(callsOf(api, 'POST').single.path, _path(invitedId, '/invitation'));
    expect(find.text('Invitation renvoyée'), findsOneWidget);
    await tapText(tester, 'Annuler l’invitation');
    await tapText(tester, 'Oui, annuler');
    expect(callsOf(api, 'DELETE').single.path, _path(invitedId));
    expect(find.text('Invitation annulée'), findsOneWidget);
  });

  testWidgets('un renvoi trop rapproché affiche le refus du serveur', (
    tester,
  ) async {
    final backend = TeamBackend(
      overrides: {
        'POST ${_path(invitedId, '/invitation')}': apiProblem(
          'team/problem_resend_too_soon',
          status: 429,
        ),
      },
    );
    await _open(tester, invitedId, backend: backend);
    await tapText(tester, 'Renvoyer l’invitation');
    await tapText(tester, 'Oui, renvoyer');
    expect(
      find.text(
        'Cette invitation vient d’être envoyée. Patientez avant de la renvoyer.',
      ),
      findsOneWidget,
    );
    expect(find.text('Invitation renvoyée'), findsNothing);
  });

  testWidgets('le titulaire n’offre aucune action de gestion', (tester) async {
    await _open(tester, ownerId);
    expect(find.text('Awa Diallo (vous)'), findsOneWidget);
    expect(find.text('Changer'), findsNothing);
    expect(find.text('Désactiver le collaborateur'), findsNothing);
    expect(find.text('Retirer de l’agence'), findsNothing);
    expect(find.text('Personnaliser les accès'), findsNothing);
    expect(find.text('Modifier mon profil'), findsOneWidget);
  });

  testWidgets('un comptable consulte la fiche sans action d’écriture', (
    tester,
  ) async {
    await _open(
      tester,
      adminId,
      backend: TeamBackend(roles: 'team/roles_accountant'),
    );
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.text('Changer'), findsNothing);
    expect(find.text('Désactiver le collaborateur'), findsNothing);
    expect(find.text('Retirer de l’agence'), findsNothing);
    expect(find.text('Personnaliser les accès'), findsNothing);
  });

  testWidgets('Personnaliser les accès ouvre l’écran des accès', (
    tester,
  ) async {
    await _open(tester, adminId);
    await tapText(tester, 'Personnaliser les accès');
    expect(find.text('Droits du rôle'), findsOneWidget);
  });

  testWidgets('un membre inconnu est dit introuvable', (tester) async {
    await _open(tester, '0198a000-0000-7000-8000-0000000000ff');
    expect(find.text('Membre introuvable'), findsOneWidget);
    expect(find.text('Retour aux collaborateurs'), findsOneWidget);
  });

  testWidgets('un échec de chargement propose de réessayer', (tester) async {
    final overrides = <String, Object?>{'GET $membersPath': networkFailure()};
    await _open(tester, adminId, backend: TeamBackend(overrides: overrides));
    expect(find.text('Réessayer'), findsOneWidget);
    overrides.clear();
    await tapText(tester, 'Réessayer');
    expect(find.text('Moussa Traoré'), findsOneWidget);
  });

  testWidgets('la fiche tient à 320 px et à 200 % de texte', (tester) async {
    await _open(tester, adminId, size: const Size(320, 2400), textScale: 2);
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

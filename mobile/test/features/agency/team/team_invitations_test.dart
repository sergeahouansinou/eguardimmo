import 'package:eguardimmo/features/agency/team/screens/invitations_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'team_harness.dart';

String _path(String id, [String suffix = '']) => '$membersPath/$id$suffix';

Future<FakeApiClient> _pump(
  WidgetTester tester, {
  TeamBackend? backend,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) => pumpTeam(
  tester,
  backend ?? TeamBackend(),
  screen: const InvitationsScreen(),
  size: size,
  textScale: textScale,
);

TeamBackend _withExpiredAndAccepted() {
  final backend = TeamBackend();
  backend.members[1]['invited_at'] = '2026-12-01T09:00:00+00:00';
  backend.members[2]['invited_at'] = '2026-12-10T09:00:00+00:00';
  return backend;
}

void main() {
  testWidgets('les invitations en attente sont affichées par défaut', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Invitations'), findsWidgets);
    expect(find.text('En attente (1)'), findsOneWidget);
    expect(find.text('fatou@example.com'), findsOneWidget);
    expect(find.text('Fatou Ndiaye · Gestionnaire'), findsOneWidget);
    expect(
      find.text('Envoyée le 19 déc. 2026, valable jusqu’au 26 déc. 2026'),
      findsOneWidget,
    );
    expect(find.text('Renvoyer'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
  });

  testWidgets('le filtre montre les invitations expirées', (tester) async {
    await _pump(tester, backend: _withExpiredAndAccepted());
    expect(find.text('En attente (0)'), findsOneWidget);
    expect(find.text('Aucune invitation'), findsOneWidget);
    expect(find.text('Aucune invitation en attente.'), findsOneWidget);
    await tapText(tester, 'En attente (0)');
    await tapText(tester, 'Expirées (1)');
    expect(find.text('fatou@example.com'), findsOneWidget);
    expect(
      find.text('Envoyée le 10 déc. 2026, expirée le 17 déc. 2026'),
      findsOneWidget,
    );
    expect(find.text('Renvoyer'), findsOneWidget);
    expect(find.text('Annuler'), findsNothing);
  });

  testWidgets('une invitation acceptée mène à la fiche du membre', (
    tester,
  ) async {
    await _pump(tester, backend: _withExpiredAndAccepted());
    await tapText(tester, 'En attente (0)');
    await tapText(tester, 'Acceptées (1)');
    expect(find.text('moussa.traore@agence.bj'), findsOneWidget);
    expect(find.text('Renvoyer'), findsNothing);
    await tapText(tester, 'Voir la fiche');
    expect(find.text('Collaborateur'), findsOneWidget);
    expect(find.text('Dernière connexion'), findsOneWidget);
  });

  testWidgets('aucune invitation acceptée : état vide dit', (tester) async {
    await _pump(tester);
    await tapText(tester, 'En attente (1)');
    await tapText(tester, 'Acceptées (0)');
    expect(find.text('Aucune invitation'), findsOneWidget);
    expect(find.text('Aucune invitation acceptée.'), findsOneWidget);
  });

  testWidgets('renvoyer une invitation appelle le serveur', (tester) async {
    final api = await _pump(tester);
    await tapText(tester, 'Renvoyer');
    expect(callsOf(api, 'POST'), isEmpty);
    await tapText(tester, 'Oui, renvoyer');
    expect(callsOf(api, 'POST').single.path, _path(invitedId, '/invitation'));
    expect(find.text('Invitation renvoyée'), findsOneWidget);
  });

  testWidgets('annuler une invitation demande confirmation', (tester) async {
    final api = await _pump(tester);
    await tapText(tester, 'Annuler');
    expect(
      find.text('Annuler l’invitation envoyée à fatou@example.com ?'),
      findsOneWidget,
    );
    await tapText(tester, 'Non');
    expect(callsOf(api, 'DELETE'), isEmpty);
    await tapText(tester, 'Annuler');
    await tapText(tester, 'Oui, annuler');
    expect(callsOf(api, 'DELETE').single.path, _path(invitedId));
    expect(find.text('Invitation annulée'), findsOneWidget);
    expect(find.text('Aucune invitation'), findsOneWidget);
  });

  testWidgets('le bouton d’invitation ouvre le formulaire', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('Inviter un collaborateur'));
    await tester.pumpAndSettle();
    expect(find.text('Adresse e-mail\u00a0*'), findsOneWidget);
  });

  testWidgets('un comptable ne peut ni inviter, ni renvoyer, ni annuler', (
    tester,
  ) async {
    await _pump(tester, backend: TeamBackend(roles: 'team/roles_accountant'));
    expect(find.text('fatou@example.com'), findsOneWidget);
    expect(find.byTooltip('Inviter un collaborateur'), findsNothing);
    expect(find.text('Renvoyer'), findsNothing);
    expect(find.text('Annuler'), findsNothing);
  });

  testWidgets('un échec de chargement propose de réessayer', (tester) async {
    final overrides = <String, Object?>{'GET $membersPath': networkFailure()};
    await _pump(tester, backend: TeamBackend(overrides: overrides));
    expect(find.text('Réessayer'), findsOneWidget);
    overrides.clear();
    await tapText(tester, 'Réessayer');
    expect(find.text('fatou@example.com'), findsOneWidget);
  });

  testWidgets('tient à 320 px et à 200 % de texte', (tester) async {
    await _pump(tester, size: const Size(320, 1800), textScale: 2);
    expect(find.text('fatou@example.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

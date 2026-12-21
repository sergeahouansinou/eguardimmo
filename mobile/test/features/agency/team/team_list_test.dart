import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'team_harness.dart';

void main() {
  testWidgets(
    'la liste montre rôle, statut, double authentification et sièges',
    (tester) async {
      final api = await pumpTeam(tester, TeamBackend());
      expect(find.text('Équipe et rôles'), findsOneWidget);
      expect(find.text('Awa Diallo (vous)'), findsOneWidget);
      expect(find.text('Moussa Traoré'), findsOneWidget);
      expect(find.text('Fatou Ndiaye'), findsOneWidget);
      expect(find.text('Koffi Mensah'), findsOneWidget);
      expect(
        find.textContaining('Titulaire · Double authentification activée'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Administrateur · Double authentification désactivée',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Gestionnaire · Double authentification en attente',
        ),
        findsOneWidget,
      );
      expect(find.text('Actif'), findsNWidgets(2));
      expect(find.text('Invité'), findsOneWidget);
      expect(find.text('Désactivé'), findsOneWidget);
      expect(find.textContaining('Connecté le 20 déc. 2026'), findsOneWidget);
      expect(find.text('Invité le 19 déc. 2026'), findsOneWidget);
      expect(
        find.text('4 membres · 5 sièges dans votre formule'),
        findsOneWidget,
      );
      expect(find.text('Inviter un membre'), findsOneWidget);
      expect(
        callsOf(api, 'GET').map((call) => call.path),
        contains(membersPath),
      );
    },
  );

  testWidgets('sièges illimités et double authentification exigée', (
    tester,
  ) async {
    await pumpTeam(
      tester,
      TeamBackend(
        overrides: {'GET $membersPath': apiFixture('team/members_unlimited')},
      ),
    );
    expect(find.text('1 membre · sièges illimités'), findsOneWidget);
    expect(
      find.text('La double authentification est exigée pour tous les membres.'),
      findsOneWidget,
    );
  });

  testWidgets('le filtre par statut ne garde que les membres du statut', (
    tester,
  ) async {
    await pumpTeam(tester, TeamBackend());
    await tapText(tester, 'Invités');
    expect(find.text('Fatou Ndiaye'), findsOneWidget);
    expect(find.text('Moussa Traoré'), findsNothing);
    await tapText(tester, 'Désactivés');
    expect(find.text('Koffi Mensah'), findsOneWidget);
    expect(find.text('Fatou Ndiaye'), findsNothing);
    await tapText(tester, 'Tous');
    expect(find.text('Moussa Traoré'), findsOneWidget);
  });

  testWidgets('un échec de chargement propose de réessayer', (tester) async {
    final backend = TeamBackend(
      overrides: {'GET $membersPath': networkFailure()},
    );
    final api = await pumpTeam(tester, backend);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Moussa Traoré'), findsNothing);
    backend.overrides.clear();
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(callsOf(api, 'GET').where((c) => c.path == membersPath).length, 2);
  });

  testWidgets('un comptable ne voit aucune action d’écriture', (tester) async {
    await pumpTeam(tester, TeamBackend(roles: 'agency/roles_accountant'));
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.text('Inviter un membre'), findsNothing);
    await openMember(tester, 'Moussa');
    expect(find.text('Administrateur'), findsWidgets);
    expect(find.text('Changer le rôle'), findsNothing);
    expect(find.text('Désactiver l’accès'), findsNothing);
    expect(find.text('Supprimer le membre'), findsNothing);
  });

  testWidgets('un comptable peut quand même modifier son profil', (
    tester,
  ) async {
    await pumpTeam(tester, TeamBackend(roles: 'agency/roles_accountant'));
    await tapText(tester, 'Mon profil dans l’agence');
    expect(find.byType(AppSheet), findsOneWidget);
  });

  testWidgets('la liste tient à 320 px sans débordement', (tester) async {
    await pumpTeam(
      tester,
      TeamBackend(),
      size: const Size(320, 1800),
      textScale: 1.3,
    );
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

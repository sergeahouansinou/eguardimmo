import 'package:eguardimmo/features/agency/team/screens/member_access_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'team_harness.dart';

Future<FakeApiClient> _open(
  WidgetTester tester,
  String id, {
  TeamBackend? backend,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => pumpTeam(
  tester,
  backend ?? TeamBackend(),
  screen: MemberAccessScreen(memberId: id),
  size: size,
  textScale: textScale,
);

List<RecordedCall> _writes(FakeApiClient api) =>
    api.calls.where((call) => call.method != 'GET').toList();

void main() {
  testWidgets('la page montre le collaborateur, ses accès et son périmètre', (
    tester,
  ) async {
    await _open(tester, adminId);
    expect(find.text('Collaborateur'), findsOneWidget);
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.text('moussa.traore@agence.bj'), findsOneWidget);
    expect(find.text('Administrateur'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
    expect(find.text('Accès'), findsOneWidget);
    expect(find.text('Droits du rôle'), findsOneWidget);
    expect(find.text('Accès accordés'), findsOneWidget);
    expect(find.text('66 accès'), findsNWidgets(2));
    expect(find.text('Périmètre'), findsWidgets);
    expect(find.text('Tous les biens'), findsWidgets);
  });

  testWidgets('la feuille de personnalisation s’ouvre d’emblée', (
    tester,
  ) async {
    await _open(tester, adminId);
    expect(find.text('Rôle : Administrateur'), findsOneWidget);
    expect(find.text('Droits par module'), findsOneWidget);
    expect(find.text('Mandats et parties'), findsOneWidget);
    expect(find.text('Confirmer (66 accès)'), findsOneWidget);
  });

  testWidgets('confirmer sans changement ferme la feuille sans écrire', (
    tester,
  ) async {
    final api = await _open(tester, adminId);
    await tapText(tester, 'Confirmer (66 accès)');
    expect(find.text('Rôle : Administrateur'), findsNothing);
    expect(_writes(api), isEmpty);
  });

  testWidgets('un accès modifié est refusé sans faux succès', (tester) async {
    final handle = tester.ensureSemantics();
    final api = await _open(tester, adminId);
    await tester.tap(find.bySemanticsLabel('Lire : Mandats'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmer (65 accès)'), findsOneWidget);
    await tapText(tester, 'Confirmer (65 accès)');
    expect(
      find.text(
        'Les accès personnalisés ne sont pas pris en charge par le serveur : '
        'les droits restent ceux du rôle.',
      ),
      findsOneWidget,
    );
    expect(find.text('Rôle : Administrateur'), findsOneWidget);
    expect(_writes(api), isEmpty);
    handle.dispose();
  });

  testWidgets('le périmètre « biens choisis » est refusé honnêtement', (
    tester,
  ) async {
    final api = await _open(tester, adminId);
    await tapText(tester, 'Biens choisis');
    expect(find.textContaining('n’est pas appliqué par le serveur'), findsOne);
    await tapText(tester, 'Confirmer (66 accès)');
    expect(
      find.textContaining('invitez ce membre avec « tous les biens »'),
      findsOneWidget,
    );
    expect(_writes(api), isEmpty);
  });

  testWidgets('le titulaire n’ouvre pas la feuille et n’a pas le bouton', (
    tester,
  ) async {
    await _open(tester, ownerId);
    expect(find.text('Rôle : Titulaire'), findsNothing);
    expect(find.text('Personnaliser les accès'), findsNothing);
    expect(find.text('Droits du rôle'), findsOneWidget);
  });

  testWidgets('un comptable lit les accès sans pouvoir les personnaliser', (
    tester,
  ) async {
    await _open(
      tester,
      adminId,
      backend: TeamBackend(roles: 'team/roles_accountant'),
    );
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.text('Personnaliser les accès'), findsNothing);
    expect(find.textContaining('Rôle : '), findsNothing);
  });

  testWidgets('un membre disparu de l’équipe est dit tel quel', (tester) async {
    await _open(tester, '0198a000-0000-7000-8000-0000000000ff');
    expect(find.text('Membre introuvable'), findsOneWidget);
    expect(
      find.text('Ce membre ne fait plus partie de l’équipe.'),
      findsOneWidget,
    );
  });

  testWidgets('un échec de chargement propose de réessayer', (tester) async {
    final overrides = <String, Object?>{'GET $membersPath': networkFailure()};
    final api = await _open(
      tester,
      adminId,
      backend: TeamBackend(overrides: overrides),
    );
    expect(find.text('Réessayer'), findsOneWidget);
    overrides.clear();
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(api.calls.where((c) => c.path == membersPath).length, 2);
  });

  testWidgets('la page tient à 320 px et à 200 % de texte', (tester) async {
    await _open(tester, adminId, size: const Size(320, 2400), textScale: 2);
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Confirmer (66 accès)');
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

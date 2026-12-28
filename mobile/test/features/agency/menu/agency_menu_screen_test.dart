import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/menu/agency_menu_registry.dart';
import 'package:eguardimmo/features/agency/menu/agency_menu_screen.dart';
import 'package:eguardimmo/features/agency/menu/menu_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(List<AgencyMenuDomain> domains) => MaterialApp(
  theme: AppTheme.light(),
  home: AgencyMenuScreen(domains: domains),
);

void main() {
  testWidgets('un domaine sans entrée n’est pas affiché', (tester) async {
    await tester.pumpWidget(
      _app(const [
        AgencyMenuDomain(id: 'vide', title: 'Domaine vide', entries: []),
        AgencyMenuDomain(
          id: 'plein',
          title: 'Domaine plein',
          entries: [
            AgencyMenuEntry(
              title: 'Messagerie',
              subtitle: 'Conversations',
              icon: Icons.chat_bubble_outline_rounded,
              route: '/x',
            ),
          ],
        ),
      ]),
    );
    expect(find.text('Domaine vide'), findsNothing);
    expect(find.text('Domaine plein'), findsOneWidget);
    expect(find.text('Messagerie'), findsOneWidget);
  });

  testWidgets('la recherche ignore les accents et filtre les entrées', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(agencyMenuDomains));
    expect(find.text('Équipe et rôles'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'equipe');
    await tester.pump();
    expect(find.text('Équipe et rôles'), findsOneWidget);
    expect(find.text('Messagerie'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('Aucune entrée ne correspond.'), findsOneWidget);
  });

  testWidgets('la recherche reste en place quand le menu défile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(agencyMenuDomains));
    final before = tester.getTopLeft(find.byType(TextField));
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(TextField)), before);
  });

  testWidgets('aucun renvoi « bientôt » ni vers le web dans le registre', (
    tester,
  ) async {
    for (final domain in agencyMenuDomains) {
      for (final entry in domain.entries) {
        final text = '${entry.title} ${entry.subtitle}'.toLowerCase();
        expect(text.contains('bientôt'), isFalse);
        expect(RegExp(r'\bsite\b').hasMatch(text), isFalse);
      }
    }
  });
}

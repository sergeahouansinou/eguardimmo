import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import 'staff_api.dart';

Future<void> _openTypes(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Type de conversation'));
  await tester.pumpAndSettle();
}

Future<void> _openTeamTab(WidgetTester tester) async {
  await _openTypes(tester);
  await tester.tap(find.text('Équipe (2)'));
  await tester.pumpAndSettle();
}

void main() {
  group('boîte de l’agence', () {
    testWidgets('onglets avec non lus, bouton d’écriture, rien sur le site', (
      tester,
    ) async {
      final harness = await pumpAgency(tester, StaffBackend().handle);
      expect(find.text('Locataires (3)'), findsOneWidget);
      await _openTypes(tester);
      expect(find.text('Mandants (1)'), findsOneWidget);
      expect(find.text('Équipe (2)'), findsOneWidget);
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Nouvelle conversation'), findsOneWidget);
      expect(find.textContaining('Pas d’ouverture'), findsNothing);
      expect(find.textContaining('site'), findsNothing);
      expect(
        harness.api.calls.where((c) => c.path == '$base/unread'),
        isNotEmpty,
      );
    });

    testWidgets('compteurs indisponibles : la boîte reste lisible', (
      tester,
    ) async {
      final backend = StaffBackend()
        ..override = (call) => call.path == '$base/unread'
            ? problem(503, 'service_unavailable', 'Service indisponible.')
            : null;
      await pumpAgency(tester, backend.handle);
      expect(find.text("Fuite sous l'évier"), findsOneWidget);
      expect(find.text('Locataires'), findsOneWidget);
      expect(find.text('Service indisponible.'), findsNothing);
    });

    testWidgets('recherche : /external avec q et le type, filtres masqués', (
      tester,
    ) async {
      final harness = await pumpAgency(tester, StaffBackend().handle);
      expect(find.text('Toutes'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Kpossou');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      final search = harness.api.calls.lastWhere(
        (c) => c.path == '$base/external',
      );
      expect(search.query?['q'], 'Kpossou');
      expect(search.query?['tab'], 'tenant');
      expect(search.query?['page'], 1);
      expect(find.text("Fuite sous l'évier"), findsOneWidget);
      expect(find.text('Toutes'), findsNothing);
      await tester.tap(find.byTooltip('Effacer la recherche'));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(find.text('Toutes'), findsOneWidget);
      final list = harness.api.calls.lastWhere((c) => c.path == base);
      expect(list.query?['kind'], 'tenant');
    });

    testWidgets('recherche sans résultat : message dédié', (tester) async {
      final backend = StaffBackend()
        ..override = (call) => call.path == '$base/external'
            ? {
                'data': <Object?>[],
                'meta': {'page': 1, 'per_page': 25, 'total': 0, 'last_page': 1},
              }
            : null;
      await pumpAgency(tester, backend.handle);
      await tester.enterText(find.byType(TextField), 'Zzz');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Aucune conversation'), findsOneWidget);
      expect(find.textContaining('ne correspond à « Zzz »'), findsOneWidget);
    });

    testWidgets('onglet Équipe : fils internes lus par page', (tester) async {
      final harness = await pumpAgency(tester, StaffBackend().handle);
      await _openTeamTab(tester);
      final list = harness.api.calls.lastWhere((c) => c.path == base);
      expect(list.query?['kind'], 'internal');
      expect(list.query?['page'], 1);
      expect(list.query?.containsKey('cursor'), isFalse);
      expect(find.text('Planning des visites'), findsOneWidget);
      expect(find.textContaining('Awa Traoré'), findsOneWidget);
    });

    testWidgets('recherche dans l’équipe : paramètre search du fil interne', (
      tester,
    ) async {
      final harness = await pumpAgency(tester, StaffBackend().handle);
      await _openTeamTab(tester);
      await tester.enterText(find.byType(TextField), 'Planning');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      final list = harness.api.calls.lastWhere((c) => c.path == base);
      expect(list.query?['kind'], 'internal');
      expect(list.query?['search'], 'Planning');
      expect(
        harness.api.calls.where((c) => c.path == '$base/external'),
        isEmpty,
      );
    });

    testWidgets('rôle sans droit : message du serveur et reprise', (
      tester,
    ) async {
      final backend = StaffBackend()
        ..override = (call) => call.path == base && call.method == 'GET'
            ? problem(
                403,
                'role_forbidden',
                'Votre rôle ne permet pas cette action.',
              )
            : null;
      await pumpAgency(tester, backend.handle);
      expect(
        find.text('Votre rôle ne permet pas cette action.'),
        findsOneWidget,
      );
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('« Nouvelle conversation » ouvre la feuille du type affiché', (
      tester,
    ) async {
      final harness = await pumpAgency(tester, StaffBackend().handle);
      await _openTypes(tester);
      await tester.tap(find.text('Mandants (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Nouvelle conversation'));
      await tester.pumpAndSettle();
      expect(find.text('Rechercher un utilisateur…'), findsOneWidget);
      expect(harness.router.current.name, RouteName.messages);
      expect(
        harness.api.calls.any((c) => c.path == '/org/$org/reporting/mandants'),
        isTrue,
      );
    });

    for (final size in const [Size(320, 640), Size(375, 667)]) {
      testWidgets('${size.width.toInt()} px, texte x1,6 : aucun débordement', (
        tester,
      ) async {
        await pumpAgency(
          tester,
          StaffBackend().handle,
          size: size,
          textScale: 1.6,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}

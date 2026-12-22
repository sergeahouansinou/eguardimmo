import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/spaces/widgets/space_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/owner_api.dart';
import 'owner_finance_api.dart';

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = ownerFinanceApi,
  Size size = const Size(390, 4000),
}) => openOwner(tester, RouteName.ownerHome, handler: handler, size: size);

FakeHandler _agencies(Object? Function() answer) =>
    (call) => call.method == 'GET' && call.path == '/owner/agencies'
    ? answer()
    : ownerFinanceApi(call);

void main() {
  group('accès propriétaire', () {
    testWidgets('plusieurs agences : le choix change les requêtes', (
      tester,
    ) async {
      final app = await _open(tester);
      expect(find.text('Accès en lecture seule.'), findsNothing);
      await tester.ensureVisible(find.byIcon(SpIcons.chevronDown).first);
      await tester.tap(find.byIcon(SpIcons.chevronDown).first);
      await tester.pumpAndSettle();
      expect(find.text('Agence du Lac · Famille Dossou'), findsOneWidget);
      expect(find.text('Cabinet Horizon · SCI Les Palmiers'), findsOneWidget);
      await tester.tap(find.text('Cabinet Horizon · SCI Les Palmiers'));
      await tester.pumpAndSettle();
      final homeCalls = app.api.calls.where((c) => c.path == '/owner/home');
      expect(homeCalls.last.query, {'agency': otherAgencyId});
      expect(find.textContaining('Accès en lecture seule.'), findsOneWidget);
      expect(find.textContaining('jusqu’au 31 déc. 2026'), findsOneWidget);
    });

    testWidgets('une seule agence : aucun sélecteur', (tester) async {
      final one = apiObject('owner/agencies');
      (one['data']! as List<Object?>).removeLast();
      await _open(tester, handler: _agencies(() => one));
      expect(find.text('Novembre 2026'), findsOneWidget);
      expect(find.byIcon(SpIcons.chevronDown), findsNothing);
    });

    testWidgets('aucun accès : message dédié, aucune donnée', (tester) async {
      await _open(tester, handler: _agencies(() => {'data': <Object?>[]}));
      expect(find.text('Aucun accès propriétaire'), findsOneWidget);
      expect(
        find.text('Aucun accès propriétaire n’est rattaché à votre compte.'),
        findsOneWidget,
      );
      expect(find.text('Novembre 2026'), findsNothing);
    });

    testWidgets('accès refusé par le serveur : message puis reprise', (
      tester,
    ) async {
      var deny = true;
      await _open(
        tester,
        handler: (call) => call.path == '/owner/agencies' && deny
            ? problem(403, 'forbidden', 'Espace non autorisé.')
            : ownerFinanceApi(call),
      );
      expect(find.text('Espace non autorisé.'), findsOneWidget);
      deny = false;
      await tapText(tester, 'Réessayer');
      expect(find.text('Novembre 2026'), findsOneWidget);
    });

    testWidgets('déconnecté : invitation à se connecter, aucune requête', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        handler: ownerFinanceApi,
        location: RouteName.ownerHome,
        signedIn: false,
      );
      expect(find.text('Connexion requise'), findsOneWidget);
      expect(app.api.calls.where((c) => c.path.startsWith('/owner')), isEmpty);
    });
  });
}

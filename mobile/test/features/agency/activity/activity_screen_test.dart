import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/agency/activity/screens/activity_screen.dart';
import 'package:eguardimmo/features/agency/subscription/subscription_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../subscription/billing_app.dart';

const _cursor = 'eyJpZCI6IjAxOTNmMDAwLTAwMDAtNzAwMC04MDAwLTAwMDAwMDAwMDAwMiJ9';
const _detailId = '0193f000-0000-7000-8000-000000000003';

class _Backend({
  var ApiException? listError,
  var ApiException? moreError,
  var String first = 'activity/list_page1',
}) {
  final List<RecordedCall> lists = [];

  Object? handle(RecordedCall call) {
    if (call.method != 'GET') return null;
    if (call.path == '$base/activity/$_detailId') {
      return apiFixture('activity/detail');
    }
    if (call.path != '$base/activity') return null;
    lists.add(call);
    if (listError != null) return listError;
    final query = call.query ?? const {};
    if (query['cursor'] == _cursor) {
      return moreError ?? apiFixture('activity/list_page2');
    }
    if (query['group'] == 'money') return apiFixture('activity/list_money');
    return apiFixture(first);
  }
}

Future<BillingApp> _open(
  WidgetTester tester,
  _Backend backend, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpBilling(
  tester,
  handler: backend.handle,
  page: activityPageFor,
  size: size,
  textScale: textScale,
);

Future<void> _filter(WidgetTester tester, String filter, String option) async {
  await tester.tap(find.byTooltip(filter));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('première page, puis « Afficher plus » ajoute la suite', (
    tester,
  ) async {
    final backend = _Backend();
    await _open(tester, backend);
    expect(find.byType(ActivityScreen), findsOneWidget);
    expect(find.text('Mise à jour du logo'), findsOneWidget);
    expect(find.text('Paiement de loyer enregistré'), findsOneWidget);
    expect(find.text('Sécurité'), findsOneWidget);
    expect(find.text('Paiement'), findsOneWidget);
    expect(find.text('Awa Diallo'), findsOneWidget);
    expect(find.textContaining('Système'), findsOneWidget);
    expect(find.text('Rôle d’un membre modifié'), findsNothing);
    final first = backend.lists.single.query!;
    expect(first['per_page'], 25);
    expect(first['sort'], 'newest');
    expect(first.containsKey('cursor'), isFalse);
    expect(first.containsKey('group'), isFalse);

    await tapText(tester, 'Afficher plus');
    expect(backend.lists.last.query!['cursor'], _cursor);
    await scrollTo(tester, find.text('Rôle d’un membre modifié'));
    expect(find.text('Rôle d’un membre modifié'), findsOneWidget);
    expect(find.text('Mise à jour du logo'), findsOneWidget);
    expect(find.text('Afficher plus'), findsNothing);
  });

  testWidgets('le filtre Argent interroge le serveur par groupe', (
    tester,
  ) async {
    final backend = _Backend();
    await _open(tester, backend);
    await _filter(tester, 'Filtrer par domaine', 'Argent');
    expect(backend.lists.last.query!['group'], 'money');
    expect(find.text('Paiement de loyer enregistré'), findsOneWidget);
    expect(find.text('Mise à jour du logo'), findsNothing);
    await _filter(tester, 'Filtrer par domaine', 'Tout');
    expect(backend.lists.last.query!.containsKey('group'), isFalse);
    expect(find.text('Mise à jour du logo'), findsOneWidget);
  });

  testWidgets('le filtre de période envoie from et to', (tester) async {
    final backend = _Backend();
    await _open(tester, backend);
    await _filter(tester, 'Filtrer par période', '30 jours');
    final query = backend.lists.last.query!;
    expect(query['from'], Formatters.isoDate(DateTime(2026, 11, 21)));
    expect(query['to'], Formatters.isoDate(DateTime(2026, 12, 22)));
  });

  testWidgets('aucune entrée : message de liste vide', (tester) async {
    await _open(tester, _Backend(first: 'activity/list_empty'));
    expect(find.text('Aucune activité'), findsOneWidget);
    expect(
      find.text('Aucune entrée ne correspond à ces filtres.'),
      findsOneWidget,
    );
  });

  testWidgets('le détail affiche référence, modifications et informations', (
    tester,
  ) async {
    final backend = _Backend();
    final app = await _open(tester, backend);
    await tapText(tester, 'Afficher plus');
    await tapText(tester, 'Rôle d’un membre modifié');
    expect(
      app.api.calls.any((c) => c.path == '$base/activity/$_detailId'),
      isTrue,
    );
    expect(find.text('REF-2026-0042'), findsOneWidget);
    expect(find.text('Modifications'), findsOneWidget);
    expect(find.text('role'), findsOneWidget);
    expect(find.text('manager → admin'), findsOneWidget);
    expect(find.text('Informations'), findsOneWidget);
    expect(find.text('method'), findsOneWidget);
    expect(find.text('web'), findsOneWidget);
    expect(find.text('Chrome sur macOS'), findsOneWidget);
    expect(find.text('203.0.113.0/24'), findsOneWidget);
  });

  testWidgets('le rôle sans droit voit le message de réserve', (tester) async {
    await _open(
      tester,
      _Backend(
        listError: apiProblem('activity/problem_role_forbidden', status: 403),
      ),
    );
    expect(
      find.text('Réservé aux titulaires et administrateurs.'),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsNothing);
    expect(find.text('Argent'), findsNothing);
  });

  testWidgets('une panne serveur propose de réessayer', (tester) async {
    await _open(
      tester,
      _Backend(
        listError: const ApiException(
          statusCode: 500,
          message: 'Erreur du serveur.',
        ),
      ),
    );
    expect(find.text('Erreur du serveur.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('un échec de « Afficher plus » garde la liste et le signale', (
    tester,
  ) async {
    await _open(
      tester,
      _Backend(
        moreError: const ApiException(
          statusCode: 500,
          message: 'Erreur du serveur.',
        ),
      ),
    );
    await tapText(tester, 'Afficher plus');
    expect(find.text('Erreur du serveur.'), findsOneWidget);
    expect(find.text('Afficher plus'), findsOneWidget);
    expect(find.text('Mise à jour du logo'), findsOneWidget);
  });

  testWidgets('320 px, texte agrandi : liste et feuille sans débordement', (
    tester,
  ) async {
    await _open(tester, _Backend(), size: const Size(320, 640), textScale: 1.5);
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Afficher plus');
    await tapText(tester, 'Rôle d’un membre modifié');
    expect(tester.takeException(), isNull);
    expect(find.text('REF-2026-0042'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'banking_fixtures.dart';

Object? bankingWrites(RecordedCall call) => switch (call.path.split('/').last) {
  'ignore' => {'data': lineJson(state: 'ignored', withSuggestion: false)},
  'validate' => {'data': reconciliationJson(status: 'validated')},
  'accept' => {
    'data': {
      'accepted': [
        {'id': suggestionId},
      ],
      'skipped': <Object?>[],
    },
  },
  'match' || 'settle' => {'data': matchJson()},
  'undo' => {'data': matchJson(undoneAt: '2026-12-20T09:00:00+00:00')},
  'restore' => {'data': lineJson()},
  _ when call.path.endsWith('/payments/account') => paymentAccountJson(
    url: 'https://connect.stripe.com/setup/e/abc',
  ),
  _ => {'data': accountJson()},
};

Future<({Harness app, BankingApi server})> openBanking(
  WidgetTester tester,
  String route, {
  Object? arguments,
  BankingApi? server,
  Size size = const Size(320, 900),
  double textScale = 1,
}) async {
  final api = server ?? BankingApi(onWrite: bankingWrites);
  final app = await pumpApp(
    tester,
    handler: (call) => api.call(call) ?? agencyApi(call),
    size: size,
    textScale: textScale,
    paymentHosts: const {'pay.fake.invalid'},
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  app.router.navigator!.pushNamed<Object?>(route, arguments: arguments);
  await tester.pumpAndSettle();
  return (app: app, server: api);
}

List<RecordedCall> bankingWritesOf(Harness app) =>
    app.api.calls.where((c) => c.method != 'GET').toList();

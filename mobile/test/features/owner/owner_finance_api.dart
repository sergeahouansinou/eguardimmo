import 'dart:convert';
import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import 'owner_property_api.dart';

const reportDecember = '0193a5e1-0000-7000-8000-000000000401';
const reportNovember = '0193a5e1-0000-7000-8000-000000000402';
const payoutPaid = '0193a5e1-0000-7000-8000-0000000000f1';
const payoutPending = '0193a5e1-0000-7000-8000-0000000000f2';
const payoutReturned = '0193a5e1-0000-7000-8000-0000000000f0';
const payoutRequestId = '0193a5e1-0000-7000-8000-000000000501';

final reportPdf = Uint8List.fromList(utf8.encode('%PDF-1.7 releve'));

/// Espace propriétaire, parties finance : chaque chemin répond avec la
/// fixture capturée sur le vrai endpoint (Resources du backend).
Object? ownerFinanceApi(RecordedCall call) {
  final path = call.path;
  if (call.method == 'GET') {
    if (path == '/owner/management-reports') {
      return apiFixture('owner/management_reports');
    }
    if (path == '/owner/management-reports/$reportDecember') {
      return apiFixture('owner/management_report_dec');
    }
    if (path == '/owner/management-reports/$reportNovember') {
      return apiFixture('owner/management_report_nov');
    }
    if (path == '/owner/payout-account') {
      return apiFixture('owner/payout_account');
    }
  }
  if (call.method == 'POST' && path.endsWith('/read')) {
    return <String, Object?>{};
  }
  if (call.method == 'POST' && path == '/owner/payout-account/requests') {
    return apiFixture('owner/payout_request');
  }
  if (call.method == 'POST' && path.endsWith('/confirm')) {
    return apiFixture('owner/payout_request_confirmed');
  }
  if (call.method == 'DELETE' && path.startsWith('/owner/payout-account/')) {
    final body = apiObject('owner/payout_request');
    (body['data']! as Map<String, Object?>)['status'] = 'withdrawn';
    return body;
  }
  if (call.method == 'DOWNLOAD' && path.endsWith('/pdf')) return reportPdf;
  return ownerHomeApi(call);
}

Future<Harness> openOwner(
  WidgetTester tester,
  String location, {
  FakeHandler handler = ownerFinanceApi,
  Size size = const Size(390, 844),
  double textScale = 1,
  AttachmentPicker? attachmentPicker,
}) => pumpApp(
  tester,
  handler: handler,
  location: location,
  size: size,
  textScale: textScale,
  profiles: [Fixtures.ownerProfile()],
  attachmentPicker: attachmentPicker,
);

FakeHandler failing(
  FakeHandler next,
  bool Function(RecordedCall call) match, {
  required bool Function() failure,
}) =>
    (call) => failure() && match(call) ? networkFailure() : next(call);

String flat(String text) => text.replaceAll(RegExp(r'\s'), ' ');

Finder flatText(String text) => find.byWidgetPredicate(
  (widget) => widget is Text && flat(widget.data ?? '') == text,
  description: 'texte « $text »',
);

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
  final finder = find.byTooltip(tooltip).first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

const List<String> financeRoutes = [
  RouteName.ownerStatement,
  RouteName.ownerPayouts,
];

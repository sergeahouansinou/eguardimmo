import 'dart:convert';
import 'dart:typed_data';

import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/features/agency/recovery/widgets/recovery_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/agency_people_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';

export '../../../helpers/agency_api.dart' show agencyOrgId;
export '../../../helpers/agency_people_api.dart'
    show
        PeopleApi,
        bailiffId,
        bailiffTermId,
        peopleInstallmentId,
        recoveryBundleId,
        recoveryCaseId,
        tenantId,
        tenantLeaseId;

final recoveryToday = DateTime(2026, 12, 22, 12);

const casePlanId = recoveryCaseId;
const caseReminderId = '01a2987f-a53a-72d4-9962-e1735b70e501';
const caseNoticeId = '01a2987f-a53a-72d4-9962-e1735b70e502';
const caseClosedId = '01a2987f-a53a-72d4-9962-e1735b70e503';
const caseLitigationId = '01a2987f-a53a-72d4-9962-e1735b70e504';

Map<String, Object?> _case({
  required String id,
  required String number,
  required String status,
  required String debtor,
  required String lease,
  required int amount,
  required String openedOn,
  String? closedOn,
  String? reason,
  int items = 1,
}) {
  final base =
      ((apiObject('agency/people/cases')['data']! as List<Object?>).first!
          as Map<String, Object?>);
  return {
    ...base,
    'id': id,
    'number': number,
    'status': status,
    'lease': {...(base['lease']! as Map<String, Object?>), 'reference': lease},
    'debtor': {...(base['debtor']! as Map<String, Object?>), 'name': debtor},
    'opened_on': openedOn,
    'closed_on': closedOn,
    'status_reason': reason,
    'items_count': items,
    'outstanding': {'amount': amount, 'currency': 'EUR'},
  };
}

Map<String, Object?> _act(String caseId, String type, String day) {
  final base =
      ((apiObject('agency/people/acts')['data']! as List<Object?>).first!
          as Map<String, Object?>);
  return {
    ...base,
    'id': '$caseId-$type-$day',
    'case_id': caseId,
    'type': type,
    'performed_on': day,
    'note': null,
  };
}

Map<String, Object?> _page(String source, List<Map<String, Object?>> data) => {
  ...apiObject(source),
  'data': data,
};

/// Serveur du recouvrement : les cinq dossiers de la liste dérivent de la
/// réponse réelle `GET /recovery/cases` (mêmes champs, autres valeurs).
class RecoveryApi() extends PeopleApi {
  late List<Map<String, Object?>> cases = [
    _case(
      id: casePlanId,
      number: 'RC-2026-0001',
      status: 'in_plan',
      debtor: 'Camille Hernandez',
      lease: 'BL-2026-71891',
      amount: 35000,
      openedOn: '2026-12-21',
      reason: 'Plan convenu',
    ),
    _case(
      id: caseReminderId,
      number: 'RC-2026-0002',
      status: 'open',
      debtor: 'Louis Martin',
      lease: 'BL-2026-00002',
      amount: 120000,
      openedOn: '2026-11-22',
      items: 2,
    ),
    _case(
      id: caseNoticeId,
      number: 'RC-2026-0003',
      status: 'open',
      debtor: 'Sophie Durand',
      lease: 'BL-2026-00003',
      amount: 250000,
      openedOn: '2026-10-22',
      items: 3,
    ),
    _case(
      id: caseClosedId,
      number: 'RC-2026-0004',
      status: 'closed',
      debtor: 'Paul Bernard',
      lease: 'BL-2026-00004',
      amount: 0,
      openedOn: '2026-09-01',
      closedOn: '2026-10-01',
      reason: 'Payé intégralement',
    ),
    _case(
      id: caseLitigationId,
      number: 'RC-2026-0005',
      status: 'open',
      debtor: 'Anne Petit',
      lease: 'BL-2026-00005',
      amount: 80000,
      openedOn: '2026-12-02',
    ),
  ];

  late Map<String, List<Map<String, Object?>>> acts = {
    casePlanId: [
      for (final act
          in apiObject('agency/people/acts')['data']! as List<Object?>)
        act! as Map<String, Object?>,
    ],
    caseReminderId: [
      _act(caseReminderId, 'call', '2026-11-25'),
      _act(caseReminderId, 'reminder', '2026-11-28'),
    ],
    caseNoticeId: [
      _act(caseNoticeId, 'reminder', '2026-10-30'),
      _act(caseNoticeId, 'formal_notice', '2026-11-20'),
    ],
    caseClosedId: [_act(caseClosedId, 'bailiff_action', '2026-09-20')],
    caseLitigationId: [_act(caseLitigationId, 'bailiff_action', '2026-12-10')],
  };

  bool partiesFilter = true;

  @override
  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (call.method == 'DOWNLOAD' &&
        call.path == '$prefix/recovery/bundles/$recoveryBundleId/download') {
      return Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF'));
    }
    if (call.method == 'GET' && call.path.startsWith(prefix)) {
      final rest = call.path.substring(prefix.length);
      final queued = script['GET $rest'];
      if (queued == null || queued.isEmpty) {
        if (rest == '/recovery/cases') {
          return _page('agency/people/cases', cases);
        }
        final detail = RegExp(r'^/recovery/cases/([^/]+)$').firstMatch(rest);
        if (detail != null && detail.group(1) != recoveryCaseId) {
          for (final item in cases) {
            if (item['id'] == detail.group(1)) {
              final base = apiObject('agency/people/case_open');
              return {
                ...base,
                'data': {...(base['data']! as Map<String, Object?>), ...item},
              };
            }
          }
        }
        final match = RegExp(r'^/recovery/cases/([^/]+)/acts$')
            .firstMatch(rest);
        if (match != null && acts.containsKey(match.group(1))) {
          return _page('agency/people/acts', acts[match.group(1)]!);
        }
        if (rest == '/parties' &&
            partiesFilter &&
            call.query?['category'] == null) {
          final text = '${call.query?['q'] ?? ''}'.toLowerCase();
          final body = apiObject('agency/people/parties');
          return {
            ...body,
            'data': [
              for (final party in body['data']! as List<Object?>)
                if (('${(party! as Map<String, Object?>)['display_name']}')
                    .toLowerCase()
                    .contains(text))
                  party,
            ],
          };
        }
      }
    }
    return super.call(call);
  }
}

Future<(Harness, RecoveryApi)> openRecovery(
  WidgetTester tester, {
  required String path,
  Object? arguments,
  RecoveryApi? server,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) async {
  final api = server ?? RecoveryApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    now: recoveryToday,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  RouterManager.go(app.router.navigator!, path, arguments: arguments);
  await tester.pumpAndSettle();
  return (app, api);
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> tapLast(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder tapTarget(String label) => find.byTooltip(label);

Finder pill(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(PillAction));

Finder moneyText(String amount) => find.textContaining(
  RegExp('^${RegExp.escape(amount).replaceAll(' ', r'\s')}\\s€\$'),
);

List<RecordedCall> writesOf(Harness app) =>
    app.api.calls.where((c) => c.method != 'GET').toList();

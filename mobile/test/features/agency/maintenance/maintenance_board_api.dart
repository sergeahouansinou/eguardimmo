import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';

const equipmentId = '01a29e65-7962-73e7-bcc0-1ef1e2dee45f';
const planId = '01a29e65-798a-711d-b9ab-50e17331827c';
const checklistItemId = '01a29e65-7990-718c-9855-79619b62172b';
const outOfServiceId = '01a29e65-7975-7289-b56e-b93b99790be3';
const inactivePlanId = '01a29e65-7996-7292-bdce-e09fc1fb2d95';
const scheduledId = '01a29e65-798f-73fe-9d1a-030229639d2c';
const inProgressId = '01a29e65-79a7-72cb-bd97-97c25343b580';

final today = DateTime(2026, 11, 25, 12);

const _fixtures = 'agency/maintenance/';

/// Serveur de la planche maintenance : lectures depuis les fixtures capturées
/// sur les Resources du backend. `script` impose la réponse suivante d'une
/// route (`METHODE /chemin`), consommée dans l'ordre. `details` désigne la
/// fixture renvoyée pour une fiche (intervention, équipement ou plan).
class MaintenanceBoardApi() {
  final Map<String, List<Object?>> script = {};
  final Map<String, String> details = {
    '/interventions/$scheduledId': 'intervention_scheduled',
    '/interventions/$inProgressId': 'intervention_in_progress',
    '/equipment/$equipmentId': 'equipment_detail',
    '/equipment/$outOfServiceId': 'equipment_detail_empty',
    '/maintenance-plans/$planId': 'plan_detail',
    '/maintenance-plans/$inactivePlanId': 'plan_detail_inactive',
  };
  String roles = 'agency/roles_manager';
  String overview = 'overview';
  String equipmentList = 'equipment_list';
  String plansList = 'plans_list';
  String interventionsList = 'interventions_list';

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return switch (call.method) {
      'GET' => _read(call, rest),
      'POST' => _write(rest),
      'PATCH' when rest.contains('/checklist/') => apiFixture(
        '${_fixtures}checklist_toggled',
      ),
      'DELETE' => const <String, Object?>{},
      _ => null,
    };
  }

  Object? _read(RecordedCall call, String rest) {
    final detail = details[rest];
    if (detail != null) return apiFixture('$_fixtures$detail');
    return switch (rest) {
      '/maintenance/overview' => apiFixture('$_fixtures$overview'),
      '/equipment' => apiFixture('$_fixtures$equipmentList'),
      '/maintenance-plans' => apiFixture('$_fixtures$plansList'),
      '/interventions' => apiFixture('$_fixtures$interventionsList'),
      '/catalog/vocabularies/intervention_nature/terms' => apiFixture(
        '${_fixtures}natures',
      ),
      '/roles' => apiFixture(roles),
      '/members' => apiFixture('agency/planning/members'),
      '/units' => apiFixture('${_fixtures}units'),
      '/properties' => apiFixture('agency/properties'),
      _ => agencyApi(call),
    };
  }

  Object? _write(String rest) {
    if (rest.endsWith('/maintenance-plans/generate')) {
      return apiFixture('${_fixtures}plans_generated');
    }
    if (rest == '/equipment') {
      return apiFixture('${_fixtures}equipment_created');
    }
    if (rest == '/maintenance-plans') {
      return apiFixture('${_fixtures}plan_created');
    }
    if (rest == '/interventions') {
      return apiFixture('${_fixtures}intervention_created');
    }
    if (rest.endsWith('/equipment/$equipmentId/status')) {
      return apiFixture('${_fixtures}equipment_status_changed');
    }
    if (rest.endsWith('/activate')) {
      return apiFixture('${_fixtures}plan_activated');
    }
    if (rest.endsWith('/deactivate')) {
      return apiFixture('${_fixtures}plan_deactivated');
    }
    if (rest.endsWith('/start')) {
      return apiFixture('${_fixtures}intervention_started');
    }
    if (rest.endsWith('/complete')) {
      return apiFixture('${_fixtures}intervention_completed_response');
    }
    if (rest.endsWith('/reopen')) {
      return apiFixture('${_fixtures}intervention_progressing');
    }
    if (rest.endsWith('/close')) {
      return apiFixture('${_fixtures}intervention_closed');
    }
    if (rest.endsWith('/cancel')) {
      return apiFixture('${_fixtures}intervention_cancelled');
    }
    return null;
  }
}

Future<(Harness, MaintenanceBoardApi)> openMaintenance(
  WidgetTester tester,
  String path, {
  Object? arguments,
  MaintenanceBoardApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) async {
  final api = server ?? MaintenanceBoardApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    now: today,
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

Future<void> tapAt(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<RecordedCall> writes(Harness app) => [
  for (final call in app.api.calls)
    if (call.method != 'GET') call,
];

ResourceArgs args(String id) => ResourceArgs(id);

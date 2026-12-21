import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';

const entryId = '01a2987d-98eb-7162-a1c0-11814453f5b4';
const exitId = '01a2987d-990f-71bb-8e05-446e77002f29';
const leaseId = '01a2987d-98c2-71b4-a8f0-ccb86d017019';
const remarkId = '01a2987d-991c-7238-884d-7c59364fa2a5';

final pdfBytes = Uint8List.fromList('%PDF-1.4\n%%EOF\n'.codeUnits);

/// Réponses du serveur d'états des lieux : lectures depuis les fixtures
/// capturées sur le vrai backend, écritures qui changent l'état servi.
class InspectionsApi() {
  Object? entry = apiFixture('agency/inspections/inspection_entry_published');
  Object? exit = apiFixture('agency/inspections/inspection_exit_draft');
  Object? rows = apiFixture('agency/inspections/reporting_inspections');
  Object? remarks = apiFixture('agency/inspections/remarks_open');
  final Map<String, List<Object?>> script = {};
  bool exitPublished = false;

  String get prefix => '/org/$agencyOrgId';

  Object? call(RecordedCall call) {
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final key = '${call.method} $rest';
    final queued = script[key];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    if (call.method == 'POST' &&
        RegExp(r'^/leases/[0-9a-f-]{36}/inspections$').hasMatch(rest)) {
      return apiFixture('agency/inspections/inspection_exit_draft');
    }
    return switch ((call.method, rest)) {
      ('GET', '/reporting/inspections') => rows,
      ('GET', '/inspections/$entryId') => entry,
      ('GET', '/inspections/$exitId') =>
        exitPublished
            ? apiFixture('agency/inspections/inspection_exit_published')
            : exit,
      ('GET', '/inspections/$entryId/remarks') => remarks,
      ('GET', '/inspections/$exitId/remarks') => apiFixture(
        'agency/inspections/remarks_none',
      ),
      ('DOWNLOAD', '/inspections/$exitId/document') ||
      ('DOWNLOAD', '/inspections/$entryId/document') => pdfBytes,
      ('POST', '/inspections/$exitId/publish') => _publishExit(),
      ('POST', '/inspection-remarks/$remarkId/answer') => _answer(),
      ('PATCH', '/inspections/$exitId') => exit,
      _ => agencyApi(call),
    };
  }

  Object? _publishExit() {
    exitPublished = true;
    return apiFixture('agency/inspections/inspection_exit_published');
  }

  Object? _answer() {
    remarks = apiFixture('agency/inspections/remarks_answered');
    return apiFixture('agency/inspections/remark_answered');
  }
}

Object? firstFormField(RecordedCall call, String name) {
  final body = call.body;
  if (body is! FormData) return null;
  for (final field in body.fields) {
    if (field.key == name) return field.value;
  }
  return null;
}

List<MapEntry<String, String>> formFields(RecordedCall call) {
  final body = call.body;
  return body is FormData ? body.fields : const [];
}

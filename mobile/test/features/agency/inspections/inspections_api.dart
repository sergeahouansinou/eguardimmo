import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';

const entryId = '01a29dd0-23ec-70e3-b8a2-cca497907532';
const exitId = '01a29dd0-2472-71dc-8d64-b974f77684af';
const draftExitId = '01a29dd0-2480-730c-b8a8-ec7dafe8e5bb';
const inspectionLeaseId = '01a29dd0-23b5-71fa-883a-f7248ca9c549';
const remarkId = '01a2987d-991c-7238-884d-7c59364fa2a5';

final Uint8List photoPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==',
);

final pdfBytes = Uint8List.fromList('%PDF-1.4\n%%EOF\n'.codeUnits);

Map<String, Object?> insFixture(String name) =>
    apiFixture('agency/inspections/$name')! as Map<String, Object?>;

/// Serveur des états des lieux : lectures depuis les fixtures capturées sur le
/// vrai backend, écritures qui répondent comme ses Resources. `script` impose
/// la réponse suivante d'une route (`METHODE /chemin`), consommée dans l'ordre.
class InspectionsApi() {
  final Map<String, List<Object?>> script = {};
  String roles = 'agency/roles_manager';
  String entry = 'inspection_recorded_show';
  String exit = 'inspection_exit_draft_show';
  String draftExit = 'inspection_exit_draft_show';
  String remarks = 'remarks_open';
  String zones = 'zones';
  String types = 'types';
  String rows = 'reporting_inspections';

  String get prefix => '/org/$agencyOrgId';

  Object? call(RecordedCall call) {
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return switch (call.method) {
      'GET' => _read(rest, call.query ?? const {}),
      'DOWNLOAD' => _download(rest),
      'POST' => _post(rest),
      'PATCH' => _patch(rest),
      'DELETE' => _delete(rest),
      _ => null,
    };
  }

  Object? _read(String rest, Map<String, Object?> query) {
    final inspection = RegExp(r'^/inspections/([0-9a-f-]{36})(/remarks)?$')
        .firstMatch(rest);
    if (inspection != null) {
      final id = inspection.group(1)!;
      if (inspection.group(2) != null) return insFixture(remarks);
      return switch (id) {
        entryId => insFixture(entry),
        exitId => insFixture(exit),
        draftExitId => insFixture(draftExit),
        _ => null,
      };
    }
    if (RegExp(r'^/leases/[0-9a-f-]{36}$').hasMatch(rest)) {
      final first = (apiFixture('agency/leases')! as Map)['data'] as List;
      return {'data': first.first};
    }
    return switch (rest) {
      '/reporting/inspections' => _rows(query),
      '/inspection-zones' => insFixture(zones),
      '/inspection-element-types' => insFixture(types),
      '/roles' => apiFixture(roles),
      '/members' => apiFixture('agency/planning/members'),
      _ => agencyApi(RecordedCall('GET', fullPath(rest))),
    };
  }

  String fullPath(String rest) => '$prefix$rest';

  Map<String, Object?> _rows(Map<String, Object?> query) {
    final all = insFixture(rows);
    final kind = query['kind'];
    if (kind == null) return all;
    final data = [
      for (final row in (all['data']! as List).cast<Map<String, Object?>>())
        if (row['kind'] == kind) row,
    ];
    return {
      ...all,
      'data': data,
      'meta': {...(all['meta']! as Map<String, Object?>), 'total': data.length},
    };
  }

  Object? _download(String rest) =>
      rest.endsWith('/document') ? pdfBytes : photoPng;

  Object? _post(String rest) {
    if (RegExp(r'^/leases/[0-9a-f-]{36}/inspections$').hasMatch(rest)) {
      return insFixture('inspection_entry_draft_created');
    }
    if (rest.endsWith('/elements')) return insFixture('element_created');
    if (rest.endsWith('/close')) {
      entry = 'inspection_recorded_show';
      return insFixture('inspection_recorded');
    }
    if (rest.endsWith('/publish')) {
      entry = 'inspection_published_show';
      return insFixture('inspection_published');
    }
    if (rest.endsWith('/send')) return insFixture('report_sent');
    if (rest.endsWith('/answer')) {
      remarks = 'remarks_answered';
      return insFixture('remark_answered');
    }
    if (rest == '/inspection-zones') {
      zones = 'zones_custom';
      return insFixture('zone_created');
    }
    if (rest == '/inspection-element-types') {
      types = 'types_custom';
      return insFixture('type_created');
    }
    return null;
  }

  Object? _delete(String rest) {
    if (rest.startsWith('/inspection-zones/')) zones = 'zones';
    if (rest.startsWith('/inspection-element-types/')) types = 'types';
    return const <String, Object?>{};
  }

  Object? _patch(String rest) => rest.startsWith('/inspection-zones/')
      ? insFixture('zone_updated')
      : insFixture('type_updated');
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

List<MapEntry<String, MultipartFile>> formFiles(RecordedCall call) {
  final body = call.body;
  return body is FormData ? body.files : const [];
}

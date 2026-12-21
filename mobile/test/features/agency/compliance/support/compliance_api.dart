import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const leaseId = '01a1ef81-4fb4-70fa-a070-6b296b02b3e9';
const unitId = '01a1ef81-4fa8-7008-9649-57ef36d615d7';
const partyId = '01a1ef81-4fb3-73be-8cc0-2f2e71a78ae5';
const dpeTypeId = '01a1ef81-6000-7000-8000-000000000004';
const guaranteeTypeId = '01a1ef81-6000-7000-8000-000000000002';
const cardCertificateId = '01a1ef81-7000-7000-8000-000000000001';
const guaranteeCertificateId = '01a1ef81-7000-7000-8000-000000000002';
const dpeCertificateId = '01a1ef81-7000-7000-8000-000000000003';
const oldDpeCertificateId = '01a1ef81-7000-7000-8000-000000000013';
const uploadedFileId = '01a1ef81-8000-7000-8000-000000000099';

Object? complianceFixture(String name) => apiFixture('agency/compliance/$name');

ApiException complianceProblem(String name, int status) =>
    apiProblem('agency/compliance/$name', status: status);

Uint8List pdfBytes([int size = 2048]) {
  final bytes = Uint8List(size);
  const header = [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34, 0x0A];
  for (var i = 0; i < header.length; i++) {
    bytes[i] = header[i];
  }
  return bytes;
}

/// Serveur simulé : lectures par fixtures, écritures par la ressource
/// renvoyée par le vrai endpoint. Une réponse (ou une erreur) peut être
/// imposée par écriture.
class ComplianceApi() {
  String roles = 'agency/roles_manager';
  Object? certificates;
  ApiException? listFailure;
  Object? summary;
  Object? types;
  Object? detail;
  Object? history;
  Object? uploadResult;
  Object? createResult;
  Object? renewResult;
  final List<Map<String, Object?>> listQueries = [];
  final List<Map<String, Object?>> searches = [];
  final List<RecordedCall> writes = [];
  final List<RecordedCall> reads = [];

  FormData? get lastUpload {
    for (final call in writes.reversed) {
      if (call.body is FormData) return call.body! as FormData;
    }
    return null;
  }

  Map<String, Object?>? get lastJson {
    for (final call in writes.reversed) {
      if (call.body is Map<String, Object?>) {
        return call.body! as Map<String, Object?>;
      }
    }
    return null;
  }

  int writesTo(String suffix) =>
      writes.where((c) => c.path.endsWith(suffix)).length;

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    return switch (call.method) {
      'GET' => _read(call, rest),
      'DOWNLOAD' => pdfBytes(),
      _ => _write(call, rest),
    };
  }

  Object? _read(RecordedCall call, String rest) {
    reads.add(call);
    final query = call.query ?? const <String, Object?>{};
    switch (rest) {
      case '/documents/certificates':
        listQueries.add(query);
        if (listFailure case final failure?) {
          final once = failure;
          listFailure = null;
          return once;
        }
        if (certificates != null) return certificates;
        return query['cursor'] == null
            ? complianceFixture('certificates')
            : complianceFixture('certificates_page_2');
      case '/documents/certificates/summary':
        return summary ?? complianceFixture('summary');
      case '/catalog/vocabularies/certificate_type/terms':
        return types ?? complianceFixture('types');
      case '/roles':
        return apiFixture(roles);
      case '/units':
        searches.add({'path': rest, ...query});
        return complianceFixture('units');
      case '/parties':
        searches.add({'path': rest, ...query});
        return complianceFixture('parties');
      case '/mandates':
        searches.add({'path': rest, ...query});
        return complianceFixture('mandates');
      case '/leases':
        searches.add({'path': rest, ...query});
        return complianceFixture('leases');
    }
    if (rest == '/documents/certificates/$dpeCertificateId') {
      return detail ?? complianceFixture('certificate');
    }
    if (rest == '/documents/certificates/$dpeCertificateId/history') {
      return history ?? complianceFixture('history');
    }
    if (rest.startsWith('/documents/certificates/')) {
      return complianceProblem('problem_not_found', 404);
    }
    if (rest.startsWith('/leases/')) {
      final data =
          (complianceFixture('leases')! as Map<String, Object?>)['data']!
              as List<Object?>;
      return {'data': data.first};
    }
    return null;
  }

  Object? _write(RecordedCall call, String rest) {
    writes.add(call);
    if (rest == '/documents/files') {
      return uploadResult ?? complianceFixture('file_uploaded');
    }
    if (rest == '/documents/certificates') {
      return createResult ?? complianceFixture('certificate_created');
    }
    if (rest.endsWith('/renew')) {
      return renewResult ?? complianceFixture('certificate_renewed');
    }
    return null;
  }
}

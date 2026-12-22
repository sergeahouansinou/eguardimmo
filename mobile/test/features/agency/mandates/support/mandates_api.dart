import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const activeId = '01a1ef81-6000-7000-8000-000000000001';
const draftId = '01a1ef81-6000-7000-8000-000000000002';
const archivedId = '01a1ef81-6000-7000-8000-000000000003';
const mandantId = '01a1ef81-4fb3-73be-8cc0-2f2e71a78af1';
const personMandantId = '01a1ef81-4fb3-73be-8cc0-2f2e71a78ae5';
const unitId = '01a1ef81-4fa8-7008-9649-57ef36d615d7';
const secondUnitId = '01a1ef81-4fa8-7008-9649-57ef36d615d8';
const lineId = '01a1ef81-6100-7000-8000-000000000001';
const documentId = '01a1ef81-6200-7000-8000-000000000001';
const uploadedFileId = '01a1ef82-0006-7000-8000-000000000020';
const libraryFileId = '01a1ef82-0006-7000-8000-000000000004';

Object? mandatesFixture(String name) => apiFixture('agency/mandates/$name');

ApiException mandatesProblem(String name, int status) =>
    apiProblem('agency/mandates/$name', status: status);

Uint8List pdfBytes([int size = 2048]) {
  final bytes = Uint8List(size);
  const header = [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34, 0x0A];
  for (var i = 0; i < header.length; i++) {
    bytes[i] = header[i];
  }
  return bytes;
}

/// Serveur simulé des mandats : les lectures répondent par les fixtures, les
/// écritures sont enregistrées dans [writes]. `script` impose la réponse
/// suivante d'une route (`METHODE /chemin`), consommée dans l'ordre ; après
/// une écriture réussie, `afterWrite` remplace la fiche servie.
class MandatesApi() {
  String roles = 'agency/roles_manager';
  Object? detail = mandatesFixture('detail_active');
  Object? afterWrite;
  Object? endRequest = mandatesFixture('end_request_none');
  Object? documents = mandatesFixture('documents');
  Object? library = mandatesFixture('library');
  Object? overview = mandatesFixture('mandate_overview');
  Object? termDefaults = mandatesFixture('term_defaults');
  Object? mandants = mandatesFixture('mandants');
  Object? activeList = mandatesFixture('list_active');
  Object? archivedList = mandatesFixture('list_archived');
  String mandateId = activeId;
  final Map<String, List<Object?>> script = {};
  final List<RecordedCall> writes = [];
  final List<RecordedCall> reads = [];

  List<RecordedCall> writesTo(String method, String suffix) => [
    for (final call in writes)
      if (call.method == method && call.path.endsWith(suffix)) call,
  ];

  Map<String, Object?> bodyOf(RecordedCall call) =>
      call.body! as Map<String, Object?>;

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final isWrite = call.method != 'GET' && call.method != 'DOWNLOAD';
    if (isWrite) {
      writes.add(call);
    } else {
      reads.add(call);
    }
    final key = '${call.method} ${rest.split('?').first}';
    final queued = script[key];
    if (queued != null && queued.isNotEmpty) {
      final next = queued.removeAt(0);
      if (isWrite && next is! Exception && afterWrite != null) {
        detail = afterWrite;
      }
      return next;
    }
    if (isWrite && afterWrite != null) detail = afterWrite;
    return switch (call.method) {
      'GET' => _read(rest, call.query ?? const {}),
      'DOWNLOAD' => pdfBytes(),
      'POST' when rest == '/mandates' => mandatesFixture('created'),
      'POST' when rest == '/documents/library' => mandatesFixture(
        'library_filed',
      ),
      'POST' when rest.endsWith('/documents/files') => mandatesFixture(
        'file_uploaded',
      ),
      'POST' when rest.endsWith('/documents') => mandatesFixture(
        'document_shared',
      ),
      _ => detail,
    };
  }

  Object? _read(String rest, Map<String, Object?> query) {
    final detailPath = '/mandates/$mandateId';
    const reporting = '/reporting';
    if (rest == detailPath) return detail;
    if (rest == '$detailPath/end-request') return endRequest;
    if (rest == '$detailPath/documents') return documents;
    if (rest == '$reporting/mandates/$mandateId') return overview;
    if (rest == '$reporting/mandates/$mandateId/termination-preview') {
      return mandatesFixture('termination_preview');
    }
    if (rest == '$reporting/mandants') return mandants;
    if (rest == '$reporting/mandants/$mandantId') {
      return mandatesFixture('mandant_overview');
    }
    if (rest == '$reporting/mandants/$mandantId/statement') {
      return mandatesFixture('statement');
    }
    return switch (rest) {
      '' => mandatesFixture('organization'),
      '/roles' => apiFixture(roles),
      '/mandates' => query['archived'] == 1 ? archivedList : activeList,
      '/mandates/term-defaults' => termDefaults,
      '/catalog/vocabularies/mandate_type/terms' => mandatesFixture(
        'mandate_types',
      ),
      '/parties' => mandatesFixture('parties'),
      '/units' => mandatesFixture('units'),
      '/documents/library' => library,
      _ => null,
    };
  }
}

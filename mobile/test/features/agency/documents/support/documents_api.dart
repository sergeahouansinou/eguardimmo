import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/agency/documents/models/library_document.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const unitId = '01a1ef81-4fa8-7008-9649-57ef36d615d7';
const leaseId = '01a1ef81-4fb4-70fa-a070-6b296b02b3e9';
const partyId = '01a1ef81-4fb3-73be-8cc0-2f2e71a78ae5';
const mandateId = '01a1ef81-5000-7000-8000-0000000000c1';
const firstDocumentId = '01a1ef82-0005-7000-8000-000000000004';
const firstFileId = '01a1ef82-0006-7000-8000-000000000004';

Object? documentsFixture(String name) => apiFixture('agency/documents/$name');

ApiException documentsProblem(String name, int status) =>
    apiProblem('agency/documents/$name', status: status);

Uint8List pdfBytes([int size = 2048]) {
  final bytes = Uint8List(size);
  const header = [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34, 0x0A];
  for (var i = 0; i < header.length; i++) {
    bytes[i] = header[i];
  }
  return bytes;
}

/// Serveur simulé du module Documents : les lectures répondent par les
/// fixtures, les écritures par la ressource d'entrée de bibliothèque. Une
/// réponse peut être imposée (`uploadResult`, `archiveResult`…).
class DocumentsApi() {
  String roles = 'agency/roles_manager';
  Object? libraryFirst;
  Object? librarySecond;
  Object? libraryArchived;
  Object? libraryFolder;
  Object? overview;
  Object? uploadResult;
  Object? archiveResult;
  Object? restoreResult;
  Object? download;
  Object? certificates;
  final List<Map<String, Object?>> libraryQueries = [];
  final List<Map<String, Object?>> searchQueries = [];
  final List<RecordedCall> writes = [];

  FormData? get lastUpload {
    for (final call in writes.reversed) {
      if (call.body is FormData) return call.body! as FormData;
    }
    return null;
  }

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    return switch (call.method) {
      'GET' => _read(rest, call.query ?? const {}),
      'DOWNLOAD' => download ?? pdfBytes(),
      _ => _write(call, rest),
    };
  }

  Object? _read(String rest, Map<String, Object?> query) {
    switch (rest) {
      case '/documents/library':
        libraryQueries.add(query);
        if (query['cursor'] != null) {
          return librarySecond ?? documentsFixture('library_page_2');
        }
        if (query['archived'] == 1) {
          return libraryArchived ?? documentsFixture('library_archived');
        }
        if (query['subject_type'] != null) {
          return libraryFolder ?? documentsFixture('library_unit');
        }
        return libraryFirst ?? documentsFixture('library_page');
      case '/documents/certificates':
        return certificates ?? apiFixture('agency/compliance/certificates');
      case '/documents/certificates/summary':
        return apiFixture('agency/compliance/summary');
      case '/catalog/vocabularies/certificate_type/terms':
        return apiFixture('agency/compliance/types');
      case '/reporting/documents':
        return overview ?? documentsFixture('register');
      case '/roles':
        return apiFixture(roles);
      case '/units':
        searchQueries.add({'path': rest, ...query});
        return documentsFixture('units');
      case '/parties':
        searchQueries.add({'path': rest, ...query});
        return documentsFixture('parties');
      case '/mandates':
        searchQueries.add({'path': rest, ...query});
        return documentsFixture('mandates');
      case '/leases':
        searchQueries.add({'path': rest, ...query});
        return apiFixture('agency/leases');
    }
    return null;
  }

  Object? _write(RecordedCall call, String rest) {
    writes.add(call);
    if (call.method == 'POST' && rest == '/documents/library') {
      return uploadResult ?? documentsFixture('library_created');
    }
    if (call.method == 'POST' && rest.endsWith('/archive')) {
      return archiveResult ?? documentsFixture('library_document_archived');
    }
    if (call.method == 'DELETE' && rest.endsWith('/archive')) {
      return restoreResult ?? documentsFixture('library_document_restored');
    }
    return null;
  }
}

LibraryDocument fixtureDocument(int index, {String fixture = 'library_page'}) {
  final data =
      (documentsFixture(fixture)! as Map<String, Object?>)['data']!
          as List<Object?>;
  return LibraryDocument.fromJson(data[index]! as Map<String, Object?>);
}

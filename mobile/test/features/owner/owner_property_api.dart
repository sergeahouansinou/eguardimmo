import 'dart:convert';
import 'dart:typed_data';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/owner_api.dart';

const unitA1 = '0193a5e1-0000-7000-8000-0000000000c1';
const unitB2 = '0193a5e1-0000-7000-8000-0000000000c2';
const unitC3 = '0193a5e1-0000-7000-8000-0000000000c3';
const mandateId = '0193a5e1-0000-7000-8000-0000000000d1';
const documentId = '0193a5e1-0000-7000-8000-0000000000d9';

final pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.7 mandat'));

Object? ownerHomeApi(RecordedCall call) {
  final path = call.path;
  if (call.method == 'GET') {
    if (path.startsWith('/owner/rent/')) return _rent(path.substring(12));
    if (path == '/owner/properties') return apiFixture('owner/properties_all');
    if (path.startsWith('/owner/properties/')) {
      return apiFixture(
        path.endsWith(unitC3) ? 'owner/property_vacant' : 'owner/property',
      );
    }
    if (path == '/owner/mandates') return apiFixture('owner/mandates');
    if (path.startsWith('/owner/mandates/')) {
      return apiFixture('owner/mandate');
    }
    if (path == '/owner/documents') {
      return apiFixture('owner/property_documents');
    }
  }
  if (call.method == 'DOWNLOAD' && path.endsWith('/download')) return pdfBytes;
  if (call.method == 'POST' && path.endsWith('/end-request')) {
    return apiFixture('owner/mandate_end_request');
  }
  if (call.method == 'DELETE' && path.endsWith('/end-request')) {
    return apiFixture('owner/mandate_end_cancelled');
  }
  return ownerApi(call);
}

Object? _rent(String month) {
  final name = switch (month) {
    '2026-11' => 'owner/rent',
    '2026-06' => 'owner/rent_empty',
    _ => 'owner/rent_previous',
  };
  final body = apiObject(name);
  (body['data']! as Map<String, Object?>)['month'] = month;
  return body;
}

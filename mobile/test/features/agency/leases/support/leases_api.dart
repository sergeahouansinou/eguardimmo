import 'dart:convert';
import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const leaseId = '01a1ef81-c100-7000-8000-0000000000a1';
const draftLeaseId = '01a1ef81-c100-7000-8000-0000000000a2';
const createdLeaseId = '01a1ef81-c100-7000-8000-0000000000a9';
const unitLineId = '01a1ef81-c700-7000-8000-000000000001';
const tenantLineId = '01a1ef81-c600-7000-8000-0000000000f2';
const noticeRequestId = '01a1ef81-cd00-7000-8000-000000000001';
const submissionId = '01a1ef81-ce00-7000-8000-000000000001';
const unitId = '01a1ef81-c300-7000-8000-0000000000c1';
const rentTermId = '01a1ef81-c900-7000-8000-0000000000b1';
const rentComponentId = '01a1ef81-c800-7000-8000-000000000001';

class LeasesApi() {
  String lease = 'agency/leases/lease_signed';
  String terms = 'agency/leases/lease_terms';
  String roles = 'agency/roles_manager';
  String tenancy = 'agency/leases/detail_tenancy';
  String balance = 'agency/leases/detail_balance';
  Object? page = apiFixture('agency/leases/lease_page');
  Object? pageNext = apiFixture('agency/leases/lease_page_next');
  final Map<String, List<Object?>> script = {};
  final List<RecordedCall> writes = [];
  final List<RecordedCall> reads = [];
  final List<RecordedCall> downloads = [];

  String get base => '/org/$agencyOrgId';
  String get leasePath => '$base/leases/$leaseId';

  Object? call(RecordedCall call) {
    if (!call.path.startsWith(base)) return null;
    if (call.method == 'DOWNLOAD') {
      downloads.add(call);
      return Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF'));
    }
    if (call.method == 'GET') {
      reads.add(call);
    } else {
      writes.add(call);
    }
    final rest = call.path.substring(base.length);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return call.method == 'GET' ? _read(call, rest) : _write(rest);
  }

  Object? _read(RecordedCall call, String rest) {
    final fixed = <String, Object?>{
      '/roles': apiFixture(roles),
      '/leases': call.query?['cursor'] == null ? page : pageNext,
      '/leases/regimes': apiFixture('agency/leases/regimes'),
      '/leases/$leaseId': apiFixture(lease),
      '/leases/$draftLeaseId': apiFixture('agency/leases/lease_draft'),
      '/leases/$leaseId/terms': apiFixture(terms),
      '/leases/$leaseId/documents': apiFixture('agency/leases/documents'),
      '/leases/$leaseId/insurance': apiFixture('agency/leases/insurance'),
      '/reporting/leases/$leaseId': apiFixture(tenancy),
      '/rent/leases/$leaseId/balance': apiFixture(balance),
      '/notice-requests': apiFixture('agency/leases/notice_requests'),
      '/catalog/vocabularies/lease_component/terms': apiFixture(
        'agency/leases/lease_components',
      ),
      '/catalog/custom-fields/lease': apiFixture('agency/leases/custom_fields'),
      '/listings/leads': apiFixture('agency/leads/list'),
      '/units': apiFixture('agency/leases/units_lookup'),
      '/parties': apiFixture('agency/leases/parties_lookup'),
    };
    return fixed[rest] ?? agencyApi(call);
  }

  Object? _write(String rest) {
    if (rest == '/leases' || rest == '/leases/$leaseId/duplicate') {
      return apiFixture('agency/leases/lease_created');
    }
    if (rest == '/documents/files') {
      return {
        'data': {'id': '01a1ef81-ca00-7000-8000-0000000000f9'},
      };
    }
    return apiFixture(lease);
  }

  List<RecordedCall> writesTo(String method, String path) => [
    for (final write in writes)
      if (write.method == method && write.path == path) write,
  ];

  static ApiException refusal(String fixture, {required int status}) =>
      apiProblem('agency/leases/$fixture', status: status);
}

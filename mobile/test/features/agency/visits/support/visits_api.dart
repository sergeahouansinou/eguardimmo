import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const visitId = '01a1ef81-7a00-7000-8000-0000000000e1';
const leadId = '01a1ef81-8a00-7000-8000-0000000000b1';
const listingId = '01a1ef81-6a00-7000-8000-0000000000a2';
const publishedListingId = '01a1ef81-6a00-7000-8000-0000000000a1';

class VisitsApi() {
  Object? upcoming = apiFixture('agency/visits/window_upcoming');
  Object? upcomingNext = apiFixture('agency/visits/window_upcoming_next');
  Object? past = apiFixture('agency/visits/window_past');
  Object? pastOlder = apiFixture('agency/visits/window_past_older');
  Object? event = apiFixture('agency/visits/event_planned');
  Object? leads = apiFixture('agency/visits/leads');
  Object? leadsNext = apiFixture('agency/visits/leads_next');
  Object? overview = apiFixture('agency/visits/listings_overview');
  Object? overviewNext = apiFixture('agency/visits/listings_overview_page2');
  Object? listing = apiFixture('agency/visits/listing_published');
  String roles = 'agency/roles_manager';
  final Map<String, List<Object?>> script = {};
  final List<RecordedCall> writes = [];

  String get planning => '/org/$agencyOrgId/planning/events';
  String get eventPath => '$planning/$visitId';
  String get listings => '/org/$agencyOrgId/listings';

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    if (call.method != 'GET') writes.add(call);
    final key = '${call.method} ${call.path.substring(prefix.length)}';
    final queued = script[key];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return _default(call, call.path.substring(prefix.length));
  }

  Object? _default(RecordedCall call, String rest) {
    if (call.method == 'GET') return _read(call, rest);
    if (rest == '/planning/events') return event;
    if (rest.endsWith('/leads/$leadId/answer')) {
      return apiFixture('agency/visits/lead_answered');
    }
    if (rest.startsWith('/listings/')) return listing;
    return event;
  }

  Object? _read(RecordedCall call, String rest) {
    if (rest == '/roles') return apiFixture(roles);
    if (rest == '/planning/events') return _window(call.query?['from']);
    if (rest.startsWith('/planning/events/')) return event;
    if (rest.startsWith('/units/')) return apiFixture('agency/visits/unit');
    if (rest.startsWith('/properties/')) {
      return apiFixture('agency/visits/property');
    }
    if (rest == '/listings/leads') {
      return call.query?['cursor'] == null ? leads : leadsNext;
    }
    if (rest == '/listings/overview') {
      return call.query?['page'] == 1 ? overview : overviewNext;
    }
    if (rest == '/listings/cities') return apiFixture('agency/visits/cities');
    if (rest.startsWith('/listings/')) return listing;
    if (rest.isEmpty) return apiFixture('agency/visits/organization');
    return agencyApi(call);
  }

  Object? _window(Object? from) => switch (from) {
    '2026-11-15' => upcoming,
    '2027-01-16' => upcomingNext,
    '2026-09-14' => past,
    '2026-07-14' => pastOlder,
    _ => apiFixture('agency/visits/window_empty'),
  };

  List<RecordedCall> writesTo(String method, String path) => [
    for (final write in writes)
      if (write.method == method && write.path == path) write,
  ];

  static ApiException refusal(String fixture, {required int status}) =>
      apiProblem('agency/visits/$fixture', status: status);
}

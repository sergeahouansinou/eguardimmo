import 'agency_api.dart';
import 'agency_people_api.dart';
import 'api_fixtures.dart';
import 'fakes.dart';

/// Serveur des écrans locataires : celui des fiches (`PeopleApi`) plus la
/// bibliothèque de documents du locataire, capturée au même format que
/// `GET /documents/library`.
class TenantsApi() extends PeopleApi {
  Object? library = apiFixture('agency/tenants/library_party');

  @override
  Object? call(RecordedCall call) {
    if (call.method == 'GET' &&
        call.path == '/org/$agencyOrgId/documents/library') {
      final queued = script['GET /documents/library'];
      if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
      return library;
    }
    return super.call(call);
  }
}

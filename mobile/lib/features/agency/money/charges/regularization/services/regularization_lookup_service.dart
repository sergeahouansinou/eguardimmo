import '../../../../../../core/services/api_client.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../../../../../core/utils/path_ids.dart';
import '../models/regularization_lookup.dart';

class const RegularizationLookupService(final ApiClient _api) {
  String _base(String organization) => '/org/${PathIds.segment(organization)}';

  Future<List<TenantChoice>> searchTenants(
    String organization,
    String text,
  ) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_base(organization)}/parties',
        query: {'q': text.trim(), 'per_page': 25},
      ),
      'locataires',
    ))
      TenantChoice.fromJson(Json.object(entry, 'locataire')),
  ];

  Future<List<LeaseChoice>> leasesOf(String organization, String party) async =>
      tenantLeases(
        await _api.get(
          '${_base(organization)}/leases/tenancies',
          query: {'parties[0]': PathIds.uuid(party)},
        ),
      );
}

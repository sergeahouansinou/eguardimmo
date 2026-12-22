import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../money/rent/models/lease_balance.dart';
import '../models/lease_tenancy.dart';

class const LeaseExtrasService(final ApiClient _api) {
  Future<LeaseTenancy> tenancy(String organization, String leaseId) async =>
      LeaseTenancy.fromJson(
        Json.data(
          await _api.get(
            '/org/${PathIds.segment(organization)}/reporting/leases/'
            '${PathIds.uuid(leaseId)}',
          ),
          'fiche location du bail',
        ),
      );

  Future<LeaseBalance> balance(String organization, String leaseId) async =>
      LeaseBalance.fromJson(
        Json.data(
          await _api.get(
            '/org/${PathIds.segment(organization)}/rent/leases/'
            '${PathIds.uuid(leaseId)}/balance',
          ),
          'solde du bail',
        ),
      );
}

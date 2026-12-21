import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/reports_access.dart';

class const ReportsAccessService(final ApiClient _api) {
  Future<ReportsAccess> access(String organization) async =>
      ReportsAccess.fromJson(
        Json.data(
          await _api.get('/org/${PathIds.segment(organization)}/roles'),
          'droits',
        ),
      );
}

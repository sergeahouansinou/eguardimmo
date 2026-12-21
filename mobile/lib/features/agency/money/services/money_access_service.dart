import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/money_access.dart';

class const MoneyAccessService(final ApiClient _api) {
  Future<MoneyAccess> access(String organization) async => MoneyAccess.fromJson(
    Json.data(
      await _api.get('/org/${PathIds.segment(organization)}/roles'),
      'droits',
    ),
  );
}

import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/closing.dart';
import '../models/commands.dart';
import '../models/trust.dart';
import 'owner_funds_http.dart';

class const TrustService(final ApiClient _api) {
  Future<TrustCoverage> coverage(String organization) async =>
      TrustCoverage.fromJson(
        Json.data(
          await OwnerFundsHttp.get(
            _api,
            organization,
            '/owner-funds/trust/coverage',
          ),
          'couverture',
        ),
      );

  Future<List<TrustDeposit>> deposits(String organization) =>
      CursorPages.collect(
        (cursor) async => TrustDeposit.page(
          await OwnerFundsHttp.get(
            _api,
            organization,
            '/owner-funds/trust/deposits',
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
        ),
      );

  Future<TrustDeposit> requestDeposit(
    String organization,
    TrustMovementCommand command, {
    required String key,
  }) async => TrustDeposit.fromJson(
    Json.data(
      await OwnerFundsHttp.post(
        _api,
        organization,
        '/owner-funds/trust/deposits',
        body: command.toBody(),
        key: key,
      ),
      'apport',
    ),
  );

  Future<TrustDeposit> confirmDeposit(
    String organization,
    String depositId, {
    required String key,
  }) async => TrustDeposit.fromJson(
    Json.data(
      await OwnerFundsHttp.post(
        _api,
        organization,
        '/owner-funds/trust/deposits/${PathIds.uuid(depositId)}/confirm',
        key: key,
      ),
      'apport',
    ),
  );

  Future<TrustTransfer> withdrawFees(
    String organization,
    TrustMovementCommand command, {
    required String key,
  }) async => TrustTransfer.fromJson(
    Json.data(
      await OwnerFundsHttp.post(
        _api,
        organization,
        '/owner-funds/trust/withdrawals',
        body: command.toBody(),
        key: key,
      ),
      'prélèvement',
    ),
  );

  Future<List<ClosedPeriod>> periods(String organization) async =>
      ClosedPeriod.list(
        await OwnerFundsHttp.get(_api, organization, '/accounting/periods'),
      );

  Future<CloseResult> closeMonth(
    String organization,
    String month, {
    required String key,
  }) async => CloseResult.fromJson(
    await OwnerFundsHttp.post(
      _api,
      organization,
      '/accounting/periods/close',
      body: {'month': month},
      key: key,
    ),
  );
}

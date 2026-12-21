import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/commands.dart';
import '../models/fee_simulation.dart';
import '../models/fee_statement.dart';
import '../models/payout_hold.dart';
import 'owner_funds_http.dart';

class const HoldsFeesService(final ApiClient _api) {
  Future<List<PayoutHold>> holds(
    String organization, {
    required bool activeOnly,
  }) => CursorPages.collect(
    (cursor) async => PayoutHold.page(
      await OwnerFundsHttp.get(
        _api,
        organization,
        '/owner-funds/holds',
        query: {
          'per_page': CursorPages.pageSize,
          if (activeOnly) 'active': 1,
          'cursor': ?cursor,
        },
      ),
    ),
  );

  Future<List<PayoutHold>> holdsOf(String organization, String mandantId) =>
      CursorPages.collect(
        (cursor) async => PayoutHold.page(
          await OwnerFundsHttp.get(
            _api,
            organization,
            '/owner-funds/holds',
            query: {
              'per_page': CursorPages.pageSize,
              'mandant': PathIds.uuid(mandantId),
              'active': 1,
              'cursor': ?cursor,
            },
          ),
        ),
      );

  Future<PayoutHold> place(
    String organization,
    HoldCommand command, {
    required String key,
  }) async => PayoutHold.fromJson(
    Json.data(
      await OwnerFundsHttp.post(
        _api,
        organization,
        '/owner-funds/holds',
        body: command.toBody(),
        key: key,
      ),
      'retenue',
    ),
  );

  Future<PayoutHold> release(
    String organization,
    String holdId, {
    required String key,
  }) async => PayoutHold.fromJson(
    Json.data(
      await OwnerFundsHttp.post(
        _api,
        organization,
        '/owner-funds/holds/${PathIds.uuid(holdId)}/release',
        key: key,
      ),
      'retenue',
    ),
  );

  Future<List<FeeStatement>> fees(String organization, {String? month}) =>
      CursorPages.collect(
        (cursor) async => FeeStatement.page(
          await OwnerFundsHttp.get(
            _api,
            organization,
            '/owner-funds/fees',
            query: {
              'per_page': CursorPages.pageSize,
              'month': ?month,
              'cursor': ?cursor,
            },
          ),
        ),
      );

  Future<List<FeeMandate>> activeMandates(String organization) =>
      CursorPages.collect(
        (cursor) async => FeeMandate.page(
          await OwnerFundsHttp.get(
            _api,
            organization,
            '/mandates',
            query: {
              'status': 'active',
              'per_page': CursorPages.pageSize,
              'cursor': ?cursor,
            },
          ),
        ),
      );

  Future<FeeSimulation> simulate(
    String organization,
    FeeSimulationCommand command,
  ) async => FeeSimulation.fromJson(
    await OwnerFundsHttp.post(
      _api,
      organization,
      '/owner-funds/fees/simulations',
      body: command.toBody(),
    ),
  );
}

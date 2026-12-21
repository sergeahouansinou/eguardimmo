import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/commands.dart';
import '../models/payout_batch.dart';
import '../models/payout_evaluation.dart';
import 'owner_funds_http.dart';

class const PayoutService(final ApiClient _api) {
  static const previewLimit = 50;

  Future<PayoutPreview> preview(String organization) async =>
      PayoutPreview.fromJson(
        await OwnerFundsHttp.get(
          _api,
          organization,
          '/owner-funds/payouts/preview',
          query: {'limit': previewLimit},
        ),
      );

  Future<PayoutEvaluation> account(
    String organization,
    String mandantId,
  ) async => PayoutEvaluation.fromJson(
    Json.data(
      await OwnerFundsHttp.get(
        _api,
        organization,
        '/owner-funds/mandants/${PathIds.uuid(mandantId)}/account',
      ),
      'compte du mandant',
    ),
  );

  Future<List<PayoutBatch>> batches(String organization) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await OwnerFundsHttp.get(
        _api,
        organization,
        '/owner-funds/batches',
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      'lots',
      PayoutBatch.fromJson,
    ),
  );

  Future<PayoutBatch> batch(String organization, String id) async =>
      PayoutBatch.fromJson(
        Json.data(
          await OwnerFundsHttp.get(
            _api,
            organization,
            '/owner-funds/batches/${PathIds.uuid(id)}',
          ),
          'lot',
        ),
      );

  Future<PayoutBatch> create(
    String organization,
    List<String> mandantIds, {
    required String key,
  }) async => _batch(
    await OwnerFundsHttp.post(
      _api,
      organization,
      '/owner-funds/batches',
      body: {'mandant_ids': mandantIds},
      key: key,
    ),
  );

  Future<PayoutBatch> toggle(
    String organization,
    PayoutBatch batch,
    PayoutItem item, {
    required bool include,
    required String key,
  }) async => _batch(
    await OwnerFundsHttp.post(
      _api,
      organization,
      '/owner-funds/batches/${PathIds.uuid(batch.id)}/items/'
      '${PathIds.uuid(item.id)}/${include ? 'include' : 'exclude'}',
      body: {'lock_version': batch.lockVersion},
      key: key,
    ),
  );

  Future<PayoutBatch> validate(
    String organization,
    PayoutBatch batch, {
    required String key,
  }) async => _batch(
    await OwnerFundsHttp.post(
      _api,
      organization,
      '/owner-funds/batches/${PathIds.uuid(batch.id)}/validate',
      body: {'lock_version': batch.lockVersion},
      key: key,
    ),
  );

  Future<PayoutBatch> cancel(
    String organization,
    PayoutBatch batch,
    String reason, {
    required String key,
  }) async => _batch(
    await OwnerFundsHttp.post(
      _api,
      organization,
      '/owner-funds/batches/${PathIds.uuid(batch.id)}/cancel',
      body: {'reason': reason, 'lock_version': batch.lockVersion},
      key: key,
    ),
  );

  Future<PayoutItem> execute(
    String organization,
    PayoutItem item,
    ExecuteCommand command, {
    required String key,
  }) => _item(organization, item, 'execute', command.toBody(), key);

  Future<PayoutItem> fail(
    String organization,
    PayoutItem item,
    String reason, {
    required String key,
  }) => _item(organization, item, 'fail', {'reason': reason}, key);

  Future<PayoutItem> returned(
    String organization,
    PayoutItem item,
    String reason, {
    required String key,
  }) => _item(organization, item, 'return', {'reason': reason}, key);

  Future<DownloadedFile> export(String organization, String batchId) =>
      OwnerFundsHttp.file(
        _api,
        organization,
        '/owner-funds/batches/${PathIds.uuid(batchId)}/export',
        allowed: const {'text/csv'},
      );

  Future<PayoutItem> _item(
    String organization,
    PayoutItem item,
    String action,
    Map<String, Object?> body,
    String key,
  ) async => PayoutItem.fromJson(
    Json.data(
      await OwnerFundsHttp.post(
        _api,
        organization,
        '/owner-funds/batches/${PathIds.uuid(item.batchId)}/items/'
        '${PathIds.uuid(item.id)}/$action',
        body: body,
        key: key,
      ),
      'reversement',
    ),
  );

  PayoutBatch _batch(Object? body) =>
      PayoutBatch.fromJson(Json.data(body, 'lot'));
}

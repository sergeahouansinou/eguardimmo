import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/movement_kind.dart';
import '../models/stock_category.dart';
import '../models/stock_drafts.dart';
import '../models/stock_item.dart';
import '../models/stock_movement.dart';
import '../models/stock_page.dart';
import '../models/stock_stats.dart';

class const StockService(final ApiClient _api) {
  static const pageSize = 25;

  Future<StockPage<StockItem>> items(
    String organization, {
    String search = '',
    StockCategory? category,
    bool lowOnly = false,
    bool? active,
    int page = 1,
  }) async => StockPage.parse(
    await _api.get(
      '${_base(organization)}/items',
      query: {
        'search': ?(search.trim().isEmpty ? null : search.trim()),
        'category': ?category?.key,
        if (lowOnly) 'low': 1,
        'active': ?(active == null ? null : (active ? 1 : 0)),
        'page': page,
        'per_page': pageSize,
      },
    ),
    'articles',
    StockItem.fromJson,
  );

  Future<StockItem> item(String organization, String id) async =>
      StockItem.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/items/${PathIds.uuid(id)}'),
          'article',
        ),
      );

  Future<StockItem> createItem(
    String organization,
    ItemDraft draft, {
    required String idempotencyKey,
  }) async => StockItem.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/items',
        body: draft.toBody(),
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'article',
    ),
  );

  Future<StockItem> updateItem(
    String organization,
    String id,
    ItemDraft draft,
  ) async => _patch(organization, id, draft.toBody());

  Future<StockItem> setActive(
    String organization,
    String id, {
    required bool active,
  }) => _patch(organization, id, {'active': active});

  Future<StockPage<StockMovement>> itemMovements(
    String organization,
    String itemId, {
    int page = 1,
    int perPage = 10,
  }) async => StockPage.parse(
    await _api.get(
      '${_base(organization)}/items/${PathIds.uuid(itemId)}/movements',
      query: {'page': page, 'per_page': perPage},
    ),
    'mouvements',
    StockMovement.fromJson,
  );

  Future<StockPage<StockMovement>> movements(
    String organization, {
    MovementKind? kind,
    int page = 1,
  }) async => StockPage.parse(
    await _api.get(
      '${_base(organization)}/movements',
      query: {'kind': ?kind?.key, 'page': page, 'per_page': pageSize},
    ),
    'mouvements',
    StockMovement.fromJson,
  );

  Future<StockMovement> recordMovement(
    String organization,
    MovementDraft draft, {
    required String idempotencyKey,
  }) async => StockMovement.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/movements',
        body: draft.toBody(),
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'mouvement',
    ),
  );

  Future<StockStats> stats(String organization) async => StockStats.fromJson(
    Json.data(await _api.get('${_base(organization)}/stats'), 'statistiques'),
  );

  Future<StockItem> _patch(
    String organization,
    String id,
    Map<String, Object?> body,
  ) async => StockItem.fromJson(
    Json.data(
      await _api.patch(
        '${_base(organization)}/items/${PathIds.uuid(id)}',
        body: body,
      ),
      'article',
    ),
  );

  static String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/inventory';
}

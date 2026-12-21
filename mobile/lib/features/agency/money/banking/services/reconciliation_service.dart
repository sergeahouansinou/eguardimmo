import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';
import '../models/bank_match.dart';
import '../models/bank_reconciliation.dart';
import '../models/bank_rule.dart';
import '../models/line_filter.dart';

typedef AcceptResult = ({int accepted, int skipped});

class const ReconciliationService(final ApiClient _api) {
  static const _idempotency = 'Idempotency-Key';

  String _org(String organization) =>
      '/org/${PathIds.segment(organization)}/banking';

  Future<List<BankLine>> lines(
    String organization, {
    required LineFilter filter,
    required DateTime today,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}/lines',
        query: {
          'per_page': CursorPages.pageSize,
          ...filter.query(today),
          'cursor': ?cursor,
        },
      ),
      'lignes',
      BankLine.fromJson,
    ),
  );

  Future<BankLine> line(String organization, String id) async =>
      BankLine.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/lines/${PathIds.uuid(id)}'),
          'ligne',
        ),
      );

  Future<List<BankSuggestion>> suggestions(
    String organization,
    List<String> lineIds,
  ) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/suggestions',
        query: {'line_ids': lineIds.map(PathIds.uuid).toList()},
      ),
      'suggestions',
    ))
      BankSuggestion.fromJson(Json.object(entry, 'suggestion')),
  ];

  /// [side] est celui de la ligne de relevé ; côté grand livre il est inversé
  /// (un encaissement débite le compte bancaire).
  Future<CursorPage<BookLine>> bookLines(
    String organization, {
    required String accountId,
    required Direction side,
    int? amount,
    String? cursor,
  }) async => CursorPages.parse(
    await _api.get(
      '${_org(organization)}/book-lines',
      query: {
        'account_id': PathIds.uuid(accountId),
        'side': side == Direction.credit ? 'debit' : 'credit',
        'limit': 50,
        'amount': ?amount,
        'cursor': ?cursor,
      },
    ),
    'écritures',
    BookLine.fromJson,
  );

  Future<BankMatch> matchLine(
    String organization,
    String lineId, {
    required List<String> journalLineIds,
    required int lockVersion,
    required String idempotencyKey,
  }) async => BankMatch.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/lines/${PathIds.uuid(lineId)}/match',
        body: {
          'journal_line_ids': journalLineIds.map(PathIds.uuid).toList(),
          'lock_version': lockVersion,
        },
        headers: {_idempotency: idempotencyKey},
      ),
      'pointage',
    ),
  );

  Future<BankMatch> settleBankCharges(
    String organization,
    String lineId, {
    required int lockVersion,
    required String idempotencyKey,
  }) async => BankMatch.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/lines/${PathIds.uuid(lineId)}/settle',
        body: {'action': 'bank_charges', 'lock_version': lockVersion},
        headers: {_idempotency: idempotencyKey},
      ),
      'règlement',
    ),
  );

  Future<BankLine> ignoreLine(
    String organization,
    String lineId, {
    required IgnoreReason reason,
    required int lockVersion,
  }) async => BankLine.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/lines/${PathIds.uuid(lineId)}/ignore',
        body: {'reason': reason.key, 'lock_version': lockVersion},
      ),
      'ligne',
    ),
  );

  Future<BankLine> restoreLine(
    String organization,
    String lineId, {
    required int lockVersion,
  }) async => BankLine.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/lines/${PathIds.uuid(lineId)}/restore',
        body: {'lock_version': lockVersion},
      ),
      'ligne',
    ),
  );

  Future<AcceptResult> acceptSuggestions(
    String organization,
    List<String> suggestionIds, {
    required String idempotencyKey,
  }) async {
    final data = Json.data(
      await _api.post(
        '${_org(organization)}/suggestions/accept',
        body: {'suggestion_ids': suggestionIds.map(PathIds.uuid).toList()},
        headers: {_idempotency: idempotencyKey},
      ),
      'suggestions acceptées',
    );
    return (
      accepted: Json.list(data['accepted'], 'accepted').length,
      skipped: Json.list(data['skipped'], 'skipped').length,
    );
  }

  Future<BankMatch> match(String organization, String id) async =>
      BankMatch.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/matches/${PathIds.uuid(id)}'),
          'pointage',
        ),
      );

  Future<BankMatch> undoMatch(
    String organization,
    String id,
    String reason,
  ) async => BankMatch.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/matches/${PathIds.uuid(id)}/undo',
        body: {'reason': reason.trim()},
      ),
      'pointage',
    ),
  );

  Future<List<BankReconciliation>> reconciliations(
    String organization, {
    String? accountId,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}/reconciliations',
        query: {
          'per_page': CursorPages.pageSize,
          'account_id': ?accountId,
          'cursor': ?cursor,
        },
      ),
      'rapprochements',
      BankReconciliation.fromJson,
    ),
  );

  Future<BankReconciliation> reconciliation(
    String organization,
    String id,
  ) async => BankReconciliation.fromJson(
    Json.data(
      await _api.get(
        '${_org(organization)}/reconciliations/${PathIds.uuid(id)}',
      ),
      'rapprochement',
    ),
  );

  Future<BankReconciliation> buildReconciliation(
    String organization, {
    required String accountId,
    required String month,
    required String idempotencyKey,
    int? bankBalance,
    ({Uint8List bytes, String name})? proof,
  }) async => BankReconciliation.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/reconciliations',
        body: FormData.fromMap({
          'bank_account_id': PathIds.uuid(accountId),
          'month': month,
          if (bankBalance != null) 'bank_balance': '$bankBalance',
          if (proof != null)
            'proof': MultipartFile.fromBytes(proof.bytes, filename: proof.name),
        }),
        headers: {_idempotency: idempotencyKey},
      ),
      'rapprochement',
    ),
  );

  Future<BankReconciliation> validateReconciliation(
    String organization,
    String id, {
    required String idempotencyKey,
  }) async => BankReconciliation.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/reconciliations/${PathIds.uuid(id)}/validate',
        headers: {_idempotency: idempotencyKey},
      ),
      'rapprochement',
    ),
  );

  String proofPath(String organization, String id) =>
      '${_org(organization)}/reconciliations/${PathIds.uuid(id)}/proof';

  Future<List<BankRule>> rules(String organization) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}/rules',
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      'règles',
      BankRule.fromJson,
    ),
  );

  Future<BankRule> createRule(String organization, BankRuleDraft draft) async =>
      BankRule.fromJson(
        Json.data(
          await _api.post('${_org(organization)}/rules', body: draft.toJson()),
          'règle',
        ),
      );

  Future<BankRule> updateRule(
    String organization,
    String id,
    BankRuleDraft draft, {
    required int lockVersion,
  }) async => BankRule.fromJson(
    Json.data(
      await _api.put(
        '${_org(organization)}/rules/${PathIds.uuid(id)}',
        body: {...draft.toJson(), 'lock_version': lockVersion},
      ),
      'règle',
    ),
  );
}

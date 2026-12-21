import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/ledger_match.dart';

class const LedgerMatchingService(final ApiClient _api) {
  Future<LedgerMatch> match(
    String organization,
    List<String> lineIds, {
    required String idempotencyKey,
  }) async => LedgerMatch.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/ledger/matches',
        body: {
          'line_ids': [for (final id in lineIds) PathIds.uuid(id)],
        },
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'lettrage',
    ),
  );

  Future<void> unmatch(String organization, String matchId) async {
    await _api.delete(
      '${_base(organization)}/ledger/matches/${PathIds.uuid(matchId)}',
    );
  }

  static String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/accounting';
}

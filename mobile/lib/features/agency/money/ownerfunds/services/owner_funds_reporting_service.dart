import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/batch_context.dart';
import '../models/closing.dart';
import '../models/mandant_payout_detail.dart';
import '../models/name_book.dart';
import '../models/payouts_overview.dart';
import 'owner_funds_http.dart';

/// Vues de lecture composées par le serveur (`/reporting/funds/*`) : noms des
/// mandants, calcul du mois, contrôles d'un lot, étapes de clôture.
class const OwnerFundsReportingService(final ApiClient _api) {
  Future<PayoutsOverview> overview(String organization, String month) async =>
      PayoutsOverview.fromJson(
        Json.data(
          await OwnerFundsHttp.get(
            _api,
            organization,
            '/reporting/funds/payouts',
            query: {'month': month},
          ),
          'vue des reversements',
        ),
      );

  Future<CursorPage<PayoutHistoryEntry>> history(
    String organization, {
    String? mandantId,
    String? cursor,
  }) async => PayoutHistoryEntry.page(
    await OwnerFundsHttp.get(
      _api,
      organization,
      '/reporting/funds/payouts/history',
      query: {'per_page': 25, 'mandant': ?mandantId, 'cursor': ?cursor},
    ),
  );

  Future<MandantPayoutDetail> mandantDetail(
    String organization,
    String mandantId,
    String month,
  ) async => MandantPayoutDetail.fromJson(
    Json.data(
      await OwnerFundsHttp.get(
        _api,
        organization,
        '/reporting/funds/payouts/mandants/${PathIds.uuid(mandantId)}',
        query: {'month': month},
      ),
      'calcul du mandant',
    ),
  );

  Future<BatchContext> batchContext(
    String organization,
    String batchId,
  ) async => BatchContext.fromJson(
    Json.data(
      await OwnerFundsHttp.get(
        _api,
        organization,
        '/reporting/funds/payouts/batches/${PathIds.uuid(batchId)}',
      ),
      'éclairage du lot',
    ),
  );

  Future<ClosingChecklist> closing(String organization, String month) async =>
      ClosingChecklist.fromJson(
        Json.data(
          await OwnerFundsHttp.get(
            _api,
            organization,
            '/reporting/funds/closing',
            query: {'month': month},
          ),
          'clôture',
        ),
      );

  /// Noms récupérés un par un ; un échec de lecture est compté (`missing`),
  /// les autres erreurs remontent.
  Future<NameBook> names(String organization, Iterable<String> ids) async {
    final unique = ids.toSet().toList();
    final found = await Future.wait([
      for (final id in unique) _partyName(organization, id),
    ]);
    final names = <String, String>{};
    var missing = 0;
    for (var i = 0; i < unique.length; i++) {
      final name = found[i];
      if (name == null) {
        missing++;
      } else {
        names[unique[i]] = name;
      }
    }
    return NameBook(names, missing: missing);
  }

  Future<DownloadedFile> managementReport(String organization, String id) =>
      OwnerFundsHttp.file(
        _api,
        organization,
        '/reporting/management-reports/${PathIds.uuid(id)}/pdf',
        allowed: const {'application/pdf'},
      );

  Future<String?> _partyName(String organization, String id) async {
    try {
      final party = Json.data(
        await OwnerFundsHttp.get(
          _api,
          organization,
          '/parties/${PathIds.uuid(id)}',
        ),
        'partie',
      );
      if (Json.boolean(party, 'is_anonymized')) return null;
      return Json.string(party, 'display_name');
    } on ApiException {
      return null;
    }
  }
}

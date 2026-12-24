import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/models/money.dart';
import '../../../core/services/api_client.dart';
import '../../../core/utils/cursor_pages.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/payout_account.dart';
import '../models/payout_entry.dart';
import '../models/report_detail.dart';
import '../models/report_summary.dart';

class const OwnerFinanceService(final ApiClient _api) {
  static const _idempotencyHeader = 'Idempotency-Key';

  Future<List<ReportSummary>> reports(String agencyId) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '/owner/management-reports',
        query: {
          'agency': agencyId,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'relevés',
      ReportSummary.fromJson,
    ),
  );

  Future<ReportDetail> report(String id) async => ReportDetail.fromJson(
    Json.data(
      await _api.get('/owner/management-reports/${PathIds.uuid(id)}'),
      'relevé',
    ),
  );

  Future<void> markReportRead(String id) async {
    await _api.post('/owner/management-reports/${PathIds.uuid(id)}/read');
  }

  Future<Uint8List> reportPdf(String id) => _api.download(
    '/owner/management-reports/${PathIds.uuid(id)}/pdf',
    allowedContentTypes: ApiClient.pdfContentTypes,
  );

  Future<PayoutsBoard> payoutsBoard(String agencyId, String accessId) async {
    final payouts = _payouts(agencyId);
    final amounts = _pendingAmounts(agencyId);
    final account = payoutAccount(accessId);
    await Future.wait<Object?>([payouts, amounts, account]);
    final page = await payouts;
    final pending = await amounts;
    return PayoutsBoard(
      entries: page.entries,
      next: NextPayout(
        date: page.next.date,
        notice: page.next.notice,
        net: pending.net,
        fees: pending.fees,
      ),
      account: await account,
    );
  }

  Future<List<PayoutEntry>> payouts(String agencyId) async =>
      (await _payouts(agencyId)).entries;

  Future<({List<PayoutEntry> entries, NextPayout next})> _payouts(
    String agencyId,
  ) async {
    var next = const NextPayout();
    final entries = await CursorPages.collect((cursor) async {
      final body = await _api.get(
        '/owner/payouts',
        query: {
          'agency': agencyId,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      );
      if (cursor == null) next = _nextOf(body, agencyId);
      return CursorPages.parse(body, 'virements', PayoutEntry.fromJson);
    });
    return (entries: entries, next: next);
  }

  NextPayout _nextOf(Object? body, String agencyId) {
    for (final entry in Json.list(
      Json.object(body, 'virements')['upcoming'],
      'upcoming',
    )) {
      final upcoming = Json.object(entry, 'virement prévu');
      if (Json.string(Json.child(upcoming, 'agency'), 'id') != agencyId) {
        continue;
      }
      final notice = Json.childOrNull(upcoming, 'notice');
      return NextPayout(
        date: upcoming['date'] == null ? null : Json.day(upcoming, 'date'),
        notice: notice == null ? null : Json.string(notice, 'message'),
      );
    }
    return const NextPayout();
  }

  Future<({Money? net, Money? fees})> _pendingAmounts(String agencyId) async {
    final home = Json.data(
      await _api.get('/owner/home', query: {'agency': agencyId}),
      'accueil',
    );
    final payouts = Json.childOrNull(home, 'payouts');
    final pending = payouts == null
        ? null
        : Json.childOrNull(payouts, 'pending');
    if (pending == null) return (net: null, fees: null);
    return (
      net: Money.fromJson(pending, 'net'),
      fees: Money.fromJson(pending, 'fees'),
    );
  }

  Future<PayoutAccount?> payoutAccount(String accessId) async {
    for (final entry in Json.dataList(
      await _api.get('/owner/payout-account'),
      'compte de versement',
    )) {
      final line = Json.object(entry, 'compte de versement');
      if (Json.string(line, 'access_id') == accessId) {
        return PayoutAccount.fromJson(line);
      }
    }
    return null;
  }

  Future<PayoutAccountRequest> requestAccountChange(
    String accessId,
    PayoutAccountInput input, {
    required String idempotencyKey,
  }) async => PayoutAccountRequest.fromJson(
    Json.data(
      await _api.post(
        '/owner/payout-account/requests',
        body: FormData.fromMap({
          'access_id': accessId,
          'iban': input.normalizedIban,
          if (input.normalizedBic.isNotEmpty) 'bic': input.normalizedBic,
          'holder_name': input.holderName.trim(),
          'proof': MultipartFile.fromBytes(
            input.proof.bytes,
            filename: input.proof.name,
            contentType: DioMediaType.parse(input.proof.mimeType),
          ),
        }),
        headers: {_idempotencyHeader: idempotencyKey},
      ),
      'demande',
    ),
  );

  Future<PayoutAccountRequest> confirmAccountRequest(
    String requestId,
    String code, {
    required String idempotencyKey,
  }) async => PayoutAccountRequest.fromJson(
    Json.data(
      await _api.post(
        '/owner/payout-account/requests/${PathIds.uuid(requestId)}/confirm',
        body: {'code': code},
        headers: {_idempotencyHeader: idempotencyKey},
      ),
      'demande',
    ),
  );

  Future<PayoutAccountRequest> withdrawAccountRequest(String requestId) async =>
      PayoutAccountRequest.fromJson(
        Json.data(
          await _api.delete(
            '/owner/payout-account/requests/${PathIds.uuid(requestId)}',
          ),
          'demande',
        ),
      );
}

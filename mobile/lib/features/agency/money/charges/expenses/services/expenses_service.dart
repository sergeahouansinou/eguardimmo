import 'package:dio/dio.dart';

import '../../../../../../core/services/api_client.dart';
import '../../../../../../core/utils/cursor_pages.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../../../../../core/utils/path_ids.dart';
import '../models/expense.dart';
import '../models/expense_input.dart';
import '../models/expense_overview.dart';
import '../models/expense_queries.dart';

class const ExpensesService(final ApiClient _api) {
  static const csvTypes = {'text/csv'};

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/charges';

  String _one(String organization, String id) =>
      '${_base(organization)}/expenses/${PathIds.uuid(id)}';

  /// Lit toutes les pages de la vue d'ensemble (le tri et la recherche de
  /// l'écran portent sur l'ensemble) ; au-delà du plafond, la liste échoue
  /// plutôt que d'être tronquée en silence.
  Future<ExpensesOverview> overviewAll(
    String organization,
    ExpensesQuery query,
  ) async {
    ExpensesOverview? all;
    for (var page = 1; page <= CursorPages.maxPages; page++) {
      final next = ExpensesOverview.fromJson(
        await _api.get(
          '${_base(organization)}/expenses/overview',
          query: {...query.toQuery(), 'page': page},
        ),
      );
      all = all == null ? next : all.appended(next);
      if (!all.hasMore) return all;
    }
    throw const ListTruncatedException();
  }

  Future<List<Expense>> register(String organization, RegisterQuery query) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_base(organization)}/expenses',
            query: {
              ...query.toQuery(),
              'per_page': CursorPages.pageSize,
              'cursor': ?cursor,
            },
          ),
          'dépenses',
          Expense.fromJson,
        ),
      );

  Future<Expense> show(String organization, String id) async =>
      _expense(await _api.get(_one(organization, id)));

  Future<Expense> record(
    String organization,
    ExpenseInput input, {
    required String idempotencyKey,
  }) async => _expense(
    await _api.post(
      '${_base(organization)}/expenses',
      body: input.toBody(),
      headers: {'Idempotency-Key': idempotencyKey},
    ),
  );

  Future<void> attachFile(
    String organization,
    String id,
    ExpenseDocument document, {
    required String idempotencyKey,
  }) async {
    await _api.post(
      '${_one(organization, id)}/files',
      body: FormData.fromMap({'file': document.toMultipart()}),
      headers: {'Idempotency-Key': idempotencyKey},
    );
  }

  Future<Expense> approve(
    String organization,
    String id, {
    required String idempotencyKey,
  }) async => _expense(
    await _api.post(
      '${_one(organization, id)}/approve',
      headers: {'Idempotency-Key': idempotencyKey},
    ),
  );

  Future<Expense> cancel(
    String organization,
    String id,
    String reason, {
    required String idempotencyKey,
  }) async => _expense(
    await _api.post(
      '${_one(organization, id)}/cancel',
      body: {'reason': reason},
      headers: {'Idempotency-Key': idempotencyKey},
    ),
  );

  Future<DownloadedFile> file(String organization, String id, String fileId) =>
      _api.fetchFile(
        '${_one(organization, id)}/files/${PathIds.uuid(fileId)}',
        allowedContentTypes: ApiClient.attachmentContentTypes,
      );

  /// Export CSV des dépenses dont la date de pièce tombe dans la période ;
  /// le serveur exclut la borne haute, d'où le jour suivant le dernier jour.
  Future<DownloadedFile> exportCsv(
    String organization, {
    required DateTime from,
    required DateTime lastDay,
    String? propertyId,
  }) => _api.fetchFile(
    '${_base(organization)}/expenses.csv'
    '?from=${Formatters.isoDate(from)}'
    '&to=${Formatters.isoDate(lastDay.add(const Duration(days: 1)))}'
    '${propertyId == null ? '' : '&property_id=${PathIds.uuid(propertyId)}'}',
    allowedContentTypes: csvTypes,
  );

  Expense _expense(Object? body) =>
      Expense.fromJson(Json.data(body, 'dépense'));
}

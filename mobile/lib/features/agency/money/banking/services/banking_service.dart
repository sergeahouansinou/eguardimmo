import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/bank_account.dart';
import '../models/bank_enums.dart';
import '../models/bank_statement.dart';
import '../models/banking_overview.dart';
import '../models/csv_profile.dart';

class const BankingService(final ApiClient _api) {
  static const idempotencyHeader = 'Idempotency-Key';

  String _org(String organization) =>
      '/org/${PathIds.segment(organization)}/banking';

  Future<String> currency(String organization) async => Json.string(
    Json.data(
      await _api.get('/org/${PathIds.segment(organization)}'),
      'organisation',
    ),
    'currency',
  );

  Future<List<BankAccount>> accounts(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_org(organization)}/accounts'),
      'comptes',
    ))
      BankAccount.fromJson(Json.object(entry, 'compte')),
  ];

  Future<BankAccount> account(String organization, String id) async =>
      BankAccount.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/accounts/${PathIds.uuid(id)}'),
          'compte',
        ),
      );

  Future<BankingOverview> overview(
    String organization, {
    String? accountId,
  }) async => BankingOverview.fromJson(
    Json.data(
      await _api.get(
        '${_org(organization)}/overview',
        query: {'account_id': ?accountId},
      ),
      'synthèse',
    ),
  );

  Future<BankingCounts> counts(String organization) async =>
      BankingCounts.fromJson(
        Json.data(await _api.get('${_org(organization)}/counts'), 'compteurs'),
      );

  Map<String, Object?> _body(BankAccountDraft draft) => {
    'ledger_role': ?draft.ledgerRole?.key,
    'label': draft.label.trim(),
    'bank_name': draft.bankName == null || draft.bankName!.trim().isEmpty
        ? null
        : draft.bankName!.trim(),
    'holder_name': draft.holderName.trim(),
    'identifier_kind': draft.identifierKind.key,
    'identifier': draft.identifier.trim(),
    'country': draft.country == null || draft.country!.trim().isEmpty
        ? null
        : draft.country!.trim().toUpperCase(),
    'reconciliation_from': _day(draft.reconciliationFrom),
    'opening_bank_balance': draft.openingBalance,
    'csv_profile': draft.csvProfile?.toJson(),
  };

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<BankAccount> createAccount(
    String organization,
    BankAccountDraft draft, {
    required String idempotencyKey,
  }) async => BankAccount.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/accounts',
        body: _body(draft),
        headers: {idempotencyHeader: idempotencyKey},
      ),
      'compte',
    ),
  );

  Future<BankAccount> updateAccount(
    String organization,
    String id, {
    required String label,
    required CsvProfile? csvProfile,
  }) async => BankAccount.fromJson(
    Json.data(
      await _api.patch(
        '${_org(organization)}/accounts/${PathIds.uuid(id)}',
        body: {'label': label.trim(), 'csv_profile': csvProfile?.toJson()},
      ),
      'compte',
    ),
  );

  Future<BankAccount> replaceAccount(
    String organization,
    String id,
    BankAccountDraft draft, {
    required String idempotencyKey,
  }) async {
    final body = _body(draft)..remove('ledger_role');
    return BankAccount.fromJson(
      Json.data(
        await _api.post(
          '${_org(organization)}/accounts/${PathIds.uuid(id)}/replace',
          body: body,
          headers: {idempotencyHeader: idempotencyKey},
        ),
        'compte',
      ),
    );
  }

  Future<BankAccount> closeAccount(String organization, String id) async =>
      BankAccount.fromJson(
        Json.data(
          await _api.post(
            '${_org(organization)}/accounts/${PathIds.uuid(id)}/close',
          ),
          'compte',
        ),
      );

  Future<List<BankStatement>> statements(
    String organization, {
    String? accountId,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}/statements',
        query: {
          'per_page': CursorPages.pageSize,
          'account_id': ?accountId,
          'cursor': ?cursor,
        },
      ),
      'relevés',
      BankStatement.fromJson,
    ),
  );

  Future<BankStatement> statement(String organization, String id) async =>
      BankStatement.fromJson(
        Json.data(
          await _api.get(
            '${_org(organization)}/statements/${PathIds.uuid(id)}',
          ),
          'relevé',
        ),
      );

  Future<BankStatement> voidStatement(
    String organization,
    String id,
    String reason,
  ) async => BankStatement.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/statements/${PathIds.uuid(id)}/void',
        body: {'reason': reason.trim()},
      ),
      'relevé',
    ),
  );

  String statementFilePath(String organization, String id) =>
      '${_org(organization)}/statements/${PathIds.uuid(id)}/file';

  FormData _upload(Uint8List bytes, String fileName, StatementFormat format) =>
      FormData.fromMap({
        'format': format.key,
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      });

  Future<StatementPreview> previewStatement(
    String organization,
    String accountId, {
    required Uint8List bytes,
    required String fileName,
    required StatementFormat format,
  }) async => StatementPreview.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/accounts/${PathIds.uuid(accountId)}/statements/preview',
        body: _upload(bytes, fileName, format),
      ),
      'aperçu',
    ),
  );

  Future<StatementImport> importStatement(
    String organization,
    String accountId, {
    required Uint8List bytes,
    required String fileName,
    required StatementFormat format,
    required String idempotencyKey,
  }) async {
    final body = Json.object(
      await _api.post(
        '${_org(organization)}/accounts/${PathIds.uuid(accountId)}/statements',
        body: _upload(bytes, fileName, format),
        headers: {idempotencyHeader: idempotencyKey},
      ),
      'import',
    );
    return StatementImport(
      statement: BankStatement.fromJson(Json.child(body, 'data')),
      rejected: RejectedLine.list(Json.child(body, 'meta')['rejected']),
    );
  }
}

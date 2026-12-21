import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/account_ledger.dart';
import '../models/accounting_period.dart';
import '../models/journal_entry.dart';
import '../models/journal_line.dart';
import '../models/ledger_account.dart';
import '../models/ledger_summary.dart';
import '../models/line_filters.dart';
import '../models/sub_account.dart';

/// Lectures du grand livre : `/org/{organisation}/accounting/…`. Les soldes et
/// les sens débit/crédit sont ceux du serveur, jamais recalculés ici.
class const AccountingService(final ApiClient _api) {
  static const pageSize = 25;

  Future<List<LedgerAccount>> accounts(
    String organization, {
    DateTime? from,
    DateTime? asOf,
  }) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_base(organization)}/accounts',
        query: {
          if (from != null) 'from': Formatters.isoDate(from),
          if (asOf != null) 'as_of': Formatters.isoDate(asOf),
        },
      ),
      'comptes',
    ))
      LedgerAccount.fromJson(Json.object(entry, 'compte')),
  ];

  Future<LedgerSummary> summary(
    String organization, {
    required String currency,
    DateTime? asOf,
  }) async => LedgerSummary.fromJson(
    Json.data(
      await _api.get(
        '${_base(organization)}/ledger/summary',
        query: {
          'currency': currency,
          if (asOf != null) 'as_of': Formatters.isoDate(asOf),
        },
      ),
      'synthèse comptable',
    ),
  );

  Future<AccountLedger> ledger(
    String organization, {
    required String account,
    required String currency,
    required DateTime from,
    required DateTime to,
    String? party,
  }) async => AccountLedger.fromJson(
    Json.data(
      await _api.get(
        '${_base(organization)}/ledger',
        query: {
          'account': PathIds.uuid(account),
          'currency': currency,
          'from': Formatters.isoDate(from),
          'to': Formatters.isoDate(to),
          if (party != null) 'party': PathIds.uuid(party),
        },
      ),
      'grand livre',
    ),
  );

  Future<PartyBalancePage> parties(
    String organization, {
    required String account,
    required String currency,
    String query = '',
    int page = 1,
  }) async => PartyBalancePage.fromBody(
    await _api.get(
      '${_base(organization)}/accounts/${PathIds.uuid(account)}/parties',
      query: {
        'currency': currency,
        'page': page,
        'per_page': pageSize,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    ),
  );

  Future<LinePage> lines(
    String organization,
    LineFilters filters, {
    int page = 1,
    int perPage = pageSize,
  }) async => LinePage.fromBody(
    await _api.get(
      '${_base(organization)}/lines',
      query: filters.toQuery(page: page, perPage: perPage),
    ),
    'lignes',
  );

  Future<CursorPage<JournalEntry>> entries(
    String organization, {
    String? journal,
    String? lease,
    DateTime? from,
    DateTime? to,
    String? cursor,
  }) async => CursorPages.parse(
    await _api.get(
      '${_base(organization)}/entries',
      query: {
        'per_page': CursorPages.pageSize,
        'cursor': ?cursor,
        'journal': ?journal,
        if (lease != null) 'lease': PathIds.uuid(lease),
        if (from != null) 'from': Formatters.isoDate(from),
        if (to != null) 'to': Formatters.isoDate(to),
      },
    ),
    'écritures',
    JournalEntry.fromJson,
  );

  Future<JournalEntry> entry(String organization, String id) async =>
      JournalEntry.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/entries/${PathIds.uuid(id)}'),
          'écriture',
        ),
      );

  Future<List<AccountingPeriod>> periods(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_base(organization)}/periods'),
      'périodes',
    ))
      AccountingPeriod.fromJson(Json.object(entry, 'période')),
  ];

  static String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/accounting';
}

import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/installment.dart';
import '../models/lease_balance.dart';
import '../models/lease_info.dart';
import '../models/lease_terms.dart';
import '../models/rent_overview.dart';
import '../models/rent_payment.dart';
import '../models/rent_receipt.dart';
import 'paged_read.dart';

class const RentReadService(final ApiClient _api) {
  static const overviewTabs = ['all', 'unpaid', 'receipts_pending'];

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/rent';

  Future<RentOverview> overview(
    String organization, {
    required DateTime month,
    String tab = 'all',
    String? status,
  }) async {
    final rows = <OverviewRow>[];
    OverviewPage? first;
    var truncated = false;
    for (var page = 1; page <= CursorPages.maxPages; page++) {
      final current = OverviewPage.fromJson(
        await _api.get(
          '${_base(organization)}/overview',
          query: {
            'month': '${month.year}-${month.month.toString().padLeft(2, '0')}',
            'tab': tab,
            'status': ?status,
            'page': page,
            'per_page': CursorPages.pageSize,
          },
        ),
      );
      first ??= current;
      rows.addAll(current.rows);
      if (page >= current.lastPage) break;
      truncated = page == CursorPages.maxPages;
    }
    final head = first!;
    return RentOverview(
      rows: rows,
      kpis: head.kpis,
      tabs: head.tabs,
      truncated: truncated,
    );
  }

  Future<PagedRead<Installment>> installments(
    String organization, {
    String? status,
    DateTime? dueFrom,
    DateTime? dueTo,
    bool overdue = false,
    String? lease,
  }) => PagedReads.byCursor(
    (cursor) => _api.get(
      '${_base(organization)}/installments',
      query: {
        'status': ?status,
        if (dueFrom != null) 'due_from': Formatters.isoDate(dueFrom),
        if (dueTo != null) 'due_to': Formatters.isoDate(dueTo),
        if (overdue) 'overdue': 1,
        'lease': ?lease,
        'per_page': CursorPages.pageSize,
        'cursor': ?cursor,
      },
    ),
    'échéances',
    Installment.fromJson,
  );

  Future<Installment> installment(String organization, String id) async =>
      Installment.fromJson(
        Json.data(
          await _api.get(
            '${_base(organization)}/installments/${PathIds.uuid(id)}',
          ),
          'échéance',
        ),
      );

  Future<PagedRead<RentPayment>> payments(
    String organization, {
    String? status,
    String? lease,
  }) => PagedReads.byCursor(
    (cursor) => _api.get(
      '${_base(organization)}/payments',
      query: {
        'status': ?status,
        'lease': ?lease,
        'per_page': CursorPages.pageSize,
        'cursor': ?cursor,
      },
    ),
    'paiements',
    RentPayment.fromJson,
  );

  Future<RentPayment> payment(String organization, String id) async =>
      RentPayment.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/payments/${PathIds.uuid(id)}'),
          'paiement',
        ),
      );

  Future<PagedRead<RentReceipt>> receipts(
    String organization, {
    String? lease,
  }) => PagedReads.byCursor(
    (cursor) => _api.get(
      '${_base(organization)}/receipts',
      query: {
        'lease': ?lease,
        'per_page': CursorPages.pageSize,
        'cursor': ?cursor,
      },
    ),
    'quittances',
    RentReceipt.fromJson,
  );

  Future<RentReceipt> receipt(String organization, String id) async =>
      RentReceipt.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/receipts/${PathIds.uuid(id)}'),
          'quittance',
        ),
      );

  Future<LeaseBalance> leaseBalance(
    String organization,
    String leaseId,
  ) async => LeaseBalance.fromJson(
    Json.data(
      await _api.get(
        '${_base(organization)}/leases/${PathIds.uuid(leaseId)}/balance',
      ),
      'solde du bail',
    ),
  );

  String noticePath(String organization, String installmentId) =>
      '${_base(organization)}/installments/${PathIds.uuid(installmentId)}/notice/download';

  String receiptPath(String organization, String receiptId) =>
      '${_base(organization)}/receipts/${PathIds.uuid(receiptId)}/download';

  Future<DownloadedFile> file(String path) =>
      _api.fetchFile(path, allowedContentTypes: ApiClient.pdfContentTypes);

  Future<PagedRead<LeaseInfo>> leases(String organization, {String? query}) =>
      PagedReads.byCursor(
        (cursor) => _api.get(
          '/org/${PathIds.segment(organization)}/leases',
          query: {
            if (query != null && query.isNotEmpty) 'q': query,
            'per_page': CursorPages.pageSize,
            'cursor': ?cursor,
          },
        ),
        'baux',
        LeaseInfo.fromJson,
      );

  static const choicesPerPage = 30;
  Future<PagedRead<LeaseInfo>> leaseChoices(
    String organization, {
    String? query,
  }) async {
    final page = CursorPages.parse(
      await _api.get(
        '/org/${PathIds.segment(organization)}/leases',
        query: {
          if (query != null && query.isNotEmpty) 'q': query,
          'per_page': choicesPerPage,
        },
      ),
      'baux',
      LeaseInfo.fromJson,
    );
    return (items: page.items, truncated: page.nextCursor != null);
  }

  Future<LeaseInfo> lease(
    String organization,
    String leaseId,
  ) async => LeaseInfo.fromJson(
    Json.data(
      await _api.get(
        '/org/${PathIds.segment(organization)}/leases/${PathIds.uuid(leaseId)}',
      ),
      'bail',
    ),
  );

  Future<LeaseTerms> leaseTerms(
    String organization,
    String leaseId,
  ) async => LeaseTerms.fromJson(
    Json.data(
      await _api.get(
        '/org/${PathIds.segment(organization)}/leases/${PathIds.uuid(leaseId)}',
      ),
      'bail',
    ),
  );

  Future<LeaseDirectory> leaseDirectory(String organization) async {
    final read = await leases(organization);
    return LeaseDirectory({for (final lease in read.items) lease.id: lease});
  }
}

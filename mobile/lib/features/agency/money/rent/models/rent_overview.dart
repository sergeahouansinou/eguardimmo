import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'installment.dart';
import 'rent_enums.dart';

class const OverviewRow({
  required final String id,
  required final String leaseId,
  required final String? leaseReference,
  required final String? tenantName,
  required final String? unitLabel,
  required final DateTime periodStart,
  required final DateTime periodEnd,
  required final DateTime dueDate,
  required final InstallmentStatus status,
  required final bool isOverdue,
  required final Money total,
  required final Money collected,
  required final Money outstanding,
  required final DocumentRef? receipt,
  required final ReceiptState receiptState,
}) {
  factory OverviewRow.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final tenant = Json.childOrNull(json, 'tenant');
    final unit = Json.childOrNull(json, 'unit');
    final period = Json.child(json, 'period');
    final amounts = Json.child(json, 'amounts');
    return OverviewRow(
      id: Json.string(json, 'id'),
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.stringOrNull(lease, 'reference'),
      tenantName: tenant == null ? null : Json.stringOrNull(tenant, 'name'),
      unitLabel: unit == null
          ? null
          : '${Json.string(unit, 'property_name')} · ${Json.string(unit, 'reference')}',
      periodStart: Json.day(period, 'start'),
      periodEnd: Json.day(period, 'end'),
      dueDate: Json.day(json, 'due_date'),
      status: InstallmentStatus.parse(Json.string(json, 'status')),
      isOverdue: Json.boolean(json, 'is_overdue'),
      total: Money.fromJson(amounts, 'total'),
      collected: Money.fromJson(amounts, 'collected'),
      outstanding: Money.fromJson(amounts, 'outstanding'),
      receipt: DocumentRef.fromJsonOrNull(json, 'receipt'),
      receiptState: ReceiptState.parse(Json.string(json, 'receipt_state')),
    );
  }
}

class const OverviewKpis({
  required final Money called,
  required final int calledCount,
  required final Money collected,
  required final int? ratePercent,
  required final Money outstanding,
  required final int outstandingCount,
  required final int dueToCall,
}) {}

class const OverviewTabs({
  required final int all,
  required final int unpaid,
  required final int receiptsPending,
}) {}

class const OverviewPage({
  required final List<OverviewRow> rows,
  required final int page,
  required final int lastPage,
  required final OverviewKpis kpis,
  required final OverviewTabs tabs,
}) {
  factory OverviewPage.fromJson(Object? body) {
    final root = Json.object(body, 'loyers du mois');
    final meta = Json.child(root, 'meta');
    final kpis = Json.child(meta, 'kpis');
    final called = Json.child(kpis, 'called');
    final collected = Json.child(kpis, 'collected');
    final outstanding = Json.child(kpis, 'outstanding');
    final tabs = Json.child(meta, 'tabs');
    return OverviewPage(
      rows: [
        for (final entry in Json.dataList(root, 'loyers du mois'))
          OverviewRow.fromJson(Json.object(entry, 'loyer')),
      ],
      page: Json.integer(meta, 'page'),
      lastPage: Json.integer(meta, 'last_page'),
      kpis: OverviewKpis(
        called: Money.fromJson(called, 'amount'),
        calledCount: Json.integer(called, 'count'),
        collected: Money.fromJson(collected, 'amount'),
        ratePercent: Json.integerOrNull(collected, 'rate_percent'),
        outstanding: Money.fromJson(outstanding, 'amount'),
        outstandingCount: Json.integer(outstanding, 'count'),
        dueToCall: Json.integer(meta, 'due_to_call'),
      ),
      tabs: OverviewTabs(
        all: Json.integer(tabs, 'all'),
        unpaid: Json.integer(tabs, 'unpaid'),
        receiptsPending: Json.integer(tabs, 'receipts_pending'),
      ),
    );
  }
}

class const RentOverview({
  required final List<OverviewRow> rows,
  required final OverviewKpis kpis,
  required final OverviewTabs tabs,
  required final bool truncated,
}) {}

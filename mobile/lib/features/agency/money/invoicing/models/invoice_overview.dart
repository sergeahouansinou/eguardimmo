import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'invoice_row.dart';

class const InvoiceKpi({
  required final Money amount,
  required final int count,
}) {
  factory InvoiceKpi.fromJson(Map<String, Object?> json) => InvoiceKpi(
    amount: Money.fromJson(json, 'amount'),
    count: Json.integer(json, 'count'),
  );
}

/// Pièces d'une sélection et indicateurs de `GET /invoices/overview`. Les
/// compteurs d'onglets et les indicateurs ne dépendent pas de la sélection.
class const InvoiceOverview({
  required final List<InvoiceRow> rows,
  required final int total,
  required final int lastPage,
  required final Map<String, int> tabs,
  required final InvoiceKpi invoiced,
  required final InvoiceKpi receivable,
  required final InvoiceKpi overdue,
  required final InvoiceKpi drafts,
  required final Money totalNet,
  required final Money totalGross,
}) {
  factory InvoiceOverview.fromJson(Map<String, Object?> body) {
    final meta = Json.child(body, 'meta');
    final kpis = Json.child(meta, 'kpis');
    final totals = Json.child(meta, 'totals');
    return InvoiceOverview(
      rows: [
        for (final entry in Json.dataList(body, 'factures'))
          InvoiceRow.fromJson(Json.object(entry, 'facture')),
      ],
      total: Json.integer(meta, 'total'),
      lastPage: Json.integer(meta, 'last_page'),
      tabs: {
        for (final MapEntry(:key, :value) in Json.child(meta, 'tabs').entries)
          key: value is int
              ? value
              : throw FormatException('Compteur « $key » : entier attendu'),
      },
      invoiced: InvoiceKpi.fromJson(Json.child(kpis, 'invoiced')),
      receivable: InvoiceKpi.fromJson(Json.child(kpis, 'receivable')),
      overdue: InvoiceKpi.fromJson(Json.child(kpis, 'overdue')),
      drafts: InvoiceKpi.fromJson(Json.child(kpis, 'drafts')),
      totalNet: Money.fromJson(totals, 'total_net'),
      totalGross: Money.fromJson(totals, 'total_gross'),
    );
  }

  String get currency => totalGross.currency;

  int count(String tab) => tabs[tab] ?? 0;

  InvoiceOverview withRows(List<InvoiceRow> all) => InvoiceOverview(
    rows: all,
    total: total,
    lastPage: lastPage,
    tabs: tabs,
    invoiced: invoiced,
    receivable: receivable,
    overdue: overdue,
    drafts: drafts,
    totalNet: totalNet,
    totalGross: totalGross,
  );
}

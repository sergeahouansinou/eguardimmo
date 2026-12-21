import '../../../../../../core/models/money.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../common/models/charges_enums.dart';
import '../../regularization/models/statement_overview.dart';

class const Recoverable({
  required final String state,
  required final Money amount,
  required final String? rubric,
}) {
  factory Recoverable.fromJson(Map<String, Object?> json) => Recoverable(
    state: Json.string(json, 'state'),
    amount: Money.fromJson(json, 'amount'),
    rubric: Json.stringOrNull(json, 'rubric'),
  );

  bool get isNone => state == 'none';
}

/// Ligne de la vue d'ensemble : une dépense saisie (`expense`) ou une facture
/// fournisseur d'intervention (`supplier_invoice`, lecture seule).
class const ExpenseRow({
  required final SourceKind source,
  required final String id,
  required final DateTime date,
  required final DateTime? dueOn,
  required final String? reference,
  required final String? supplierName,
  required final String? propertyName,
  required final String? unitReference,
  required final String categoryLabel,
  required final String? interventionTitle,
  required final Money amount,
  required final Money? outstanding,
  required final Recoverable? recoverable,
  required final ExpenseState state,
  required final ExpenseSettlement? settlement,
}) {
  factory ExpenseRow.fromJson(Map<String, Object?> json) {
    final supplier = Json.child(json, 'supplier');
    final property = Json.childOrNull(json, 'property');
    final unit = Json.childOrNull(json, 'unit');
    final intervention = Json.childOrNull(json, 'intervention');
    final recoverable = Json.childOrNull(json, 'recoverable');
    final settlement = Json.stringOrNull(json, 'settlement');
    return ExpenseRow(
      source: SourceKind.parse(Json.string(json, 'source')),
      id: Json.string(json, 'id'),
      date: Json.day(json, 'date'),
      dueOn: json['due_on'] == null ? null : Json.day(json, 'due_on'),
      reference: Json.stringOrNull(json, 'reference'),
      supplierName: Json.stringOrNull(supplier, 'name'),
      propertyName: property == null
          ? null
          : Json.stringOrNull(property, 'name'),
      unitReference: unit == null ? null : Json.stringOrNull(unit, 'reference'),
      categoryLabel: Json.string(Json.child(json, 'category'), 'label'),
      interventionTitle: intervention == null
          ? null
          : Json.stringOrNull(intervention, 'title'),
      amount: Money.fromJson(json, 'amount'),
      outstanding: Money.fromJsonOrNull(json, 'outstanding'),
      recoverable: recoverable == null
          ? null
          : Recoverable.fromJson(recoverable),
      state: ExpenseState.parse(Json.string(json, 'state')),
      settlement: settlement == null
          ? null
          : ExpenseSettlement.parse(settlement),
    );
  }

  bool get isSupplierInvoice => source == SourceKind.supplierInvoice;

  String get title => supplierName ?? reference ?? categoryLabel;
}

class const ExpenseKpis({
  required final Money spent,
  required final int spentCount,
  required final CountedAmount toPay,
  required final CountedAmount toApprove,
  required final Money recoverable,
  required final String month,
}) {
  factory ExpenseKpis.fromJson(Map<String, Object?> json) {
    final spent = Json.child(json, 'spent');
    final recoverable = Json.child(json, 'recoverable');
    return ExpenseKpis(
      spent: Money.fromJson(spent, 'amount'),
      spentCount: Json.integer(spent, 'count'),
      toPay: CountedAmount.fromJson(json, 'to_pay'),
      toApprove: CountedAmount.fromJson(json, 'to_approve'),
      recoverable: Money.fromJson(recoverable, 'amount'),
      month: Json.string(spent, 'month'),
    );
  }
}

class const ExpenseChoices({
  required final List<OverviewChoice> categories,
  required final List<OverviewChoice> properties,
}) {
  static List<OverviewChoice> _read(Map<String, Object?> json, String key) => [
    for (final entry in Json.list(json[key], key))
      OverviewChoice.fromJson(Json.object(entry, key)),
  ];

  factory ExpenseChoices.fromJson(Map<String, Object?> json) => ExpenseChoices(
    categories: _read(json, 'categories'),
    properties: _read(json, 'properties'),
  );
}

class const ExpensesOverview({
  required final List<ExpenseRow> rows,
  required final int page,
  required final int lastPage,
  required final int total,
  required final Map<String, int> tabs,
  required final ExpenseKpis kpis,
  required final Money totalAmount,
  required final ExpenseChoices choices,
}) {
  factory ExpensesOverview.fromJson(Object? body) {
    final root = Json.object(body, 'dépenses');
    final meta = Json.child(root, 'meta');
    final tabs = Json.child(meta, 'tabs');
    return ExpensesOverview(
      rows: [
        for (final entry in Json.dataList(root, 'dépenses'))
          ExpenseRow.fromJson(Json.object(entry, 'dépense')),
      ],
      page: Json.integer(meta, 'page'),
      lastPage: Json.integer(meta, 'last_page'),
      total: Json.integer(meta, 'total'),
      tabs: {for (final key in tabs.keys) key: Json.integer(tabs, key)},
      kpis: ExpenseKpis.fromJson(Json.child(meta, 'kpis')),
      totalAmount: Money.fromJson(Json.child(meta, 'totals'), 'amount'),
      choices: ExpenseChoices.fromJson(Json.child(meta, 'choices')),
    );
  }

  bool get hasMore => page < lastPage;

  ExpensesOverview appended(ExpensesOverview next) => ExpensesOverview(
    rows: [...rows, ...next.rows],
    page: next.page,
    lastPage: next.lastPage,
    total: next.total,
    tabs: next.tabs,
    kpis: next.kpis,
    totalAmount: next.totalAmount,
    choices: next.choices,
  );
}

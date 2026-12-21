import '../../../../../../core/models/money.dart';
import '../../../../../../core/utils/json_reader.dart';

enum OnlineState(final String key, final String label) {
  paid('paid', 'Payé'),
  processing('processing', 'En cours'),
  failed('failed', 'Échoué'),
  cancelled('cancelled', 'Annulé');

  static OnlineState parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('État de paiement inconnu : $key'),
  );
}

enum OnlineTab(final String key, final String label) {
  all('all', 'Tous'),
  paid('paid', 'Payés'),
  processing('processing', 'En cours'),
  failed('failed', 'Échoués'),
}

class const OnlineFees({
  required final Money total,
  required final Money provider,
  required final Money application,
}) {
  factory OnlineFees.fromJson(Map<String, Object?> json) => OnlineFees(
    total: Money.fromJson(json, 'total'),
    provider: Money.fromJson(json, 'provider'),
    application: Money.fromJson(json, 'application'),
  );
}

class const OnlinePayment({
  required final String id,
  required final DateTime createdAt,
  required final String leaseReference,
  required final String method,
  required final Money amount,
  required final String status,
  required final OnlineState state,
  final DateTime? confirmedAt,
  final String? tenantName,
  final String? unitReference,
  final String? propertyName,
  final OnlineFees? fees,
  final Money? net,
  final String? failureCode,
}) {
  factory OnlinePayment.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'unit');
    final fees = Json.childOrNull(json, 'fees');
    return OnlinePayment(
      id: Json.string(json, 'id'),
      createdAt: Json.date(json, 'created_at'),
      confirmedAt: Json.dateOrNull(json, 'confirmed_at'),
      leaseReference:
          Json.stringOrNull(Json.child(json, 'lease'), 'reference') ?? 'Bail',
      tenantName: Json.stringOrNull(Json.child(json, 'tenant'), 'name'),
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
      propertyName: unit == null ? null : Json.string(unit, 'property_name'),
      method: Json.string(json, 'method'),
      amount: Money.fromJson(json, 'amount'),
      fees: fees == null ? null : OnlineFees.fromJson(fees),
      net: Money.fromJsonOrNull(json, 'net'),
      status: Json.string(json, 'status'),
      state: OnlineState.parse(Json.string(json, 'state')),
      failureCode: Json.stringOrNull(json, 'failure_code'),
    );
  }

  String get methodLabel => switch (method) {
    'card' => 'Carte bancaire',
    'direct_debit' => 'Prélèvement SEPA',
    _ => method,
  };

  String get statusLabel => switch (status) {
    'pending' => 'En attente du locataire',
    'processing' => 'En cours de traitement',
    'succeeded' => 'Payé',
    'failed' => 'Échoué',
    'cancelled' => 'Annulé',
    'expired' => 'Expiré',
    _ => state.label,
  };

  String get place => [?propertyName, ?unitReference].join(' · ');
}

class const OnlineKpis({
  required final Money paidAmount,
  required final int paidCount,
  required final Money processingAmount,
  required final int processingCount,
  required final int failedCount,
  required final Money feesAmount,
  required final int feesPending,
  required final DateTime month,
}) {
  factory OnlineKpis.fromJson(Map<String, Object?> json) {
    final paid = Json.child(json, 'paid');
    final processing = Json.child(json, 'processing');
    final failed = Json.child(json, 'failed');
    final fees = Json.child(json, 'fees');
    return OnlineKpis(
      month: DateTime.parse('${Json.string(paid, 'month')}-01'),
      paidAmount: Money.fromJson(paid, 'amount'),
      paidCount: Json.integer(paid, 'count'),
      processingAmount: Money.fromJson(processing, 'amount'),
      processingCount: Json.integer(processing, 'count'),
      failedCount: Json.integer(failed, 'count'),
      feesAmount: Money.fromJson(fees, 'amount'),
      feesPending: Json.integer(fees, 'pending_count'),
    );
  }
}

class const OnlinePaymentsPage({
  required final List<OnlinePayment> items,
  required final int total,
  required final int lastPage,
  required final Map<String, int> tabs,
  required final OnlineKpis kpis,
}) {
  factory OnlinePaymentsPage.fromJson(Object? body) {
    final root = Json.object(body, 'paiements en ligne');
    final meta = Json.child(root, 'meta');
    final tabs = Json.child(meta, 'tabs');
    return OnlinePaymentsPage(
      items: [
        for (final entry in Json.dataList(root, 'paiements en ligne'))
          OnlinePayment.fromJson(Json.object(entry, 'paiement')),
      ],
      total: Json.integer(meta, 'total'),
      lastPage: Json.integer(meta, 'last_page'),
      tabs: {
        for (final key in const ['all', 'paid', 'processing', 'failed'])
          key: Json.integer(tabs, key),
      },
      kpis: OnlineKpis.fromJson(Json.child(meta, 'kpis')),
    );
  }
}

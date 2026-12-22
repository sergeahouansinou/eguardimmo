import '../../../../../core/models/money.dart';
import 'online_payment_row.dart';
import 'rent_enums.dart';
import 'rent_rows.dart';

enum PaymentsTab(final String label) {
  manual('Encaissements'),
  online('En ligne'),
}

enum PaymentStatusFilter(final String label, final String? status) {
  all('Tous', null),
  recorded('Enregistrés', 'recorded'),
  cancelled('Annulés', 'cancelled'),
}

enum PaymentSort(final String label) {
  received('Date de réception'),
  amount('Montant'),
}

enum OnlineFilter(final String label, final OnlineStatus? status) {
  all('Tous', null),
  pending('En attente', OnlineStatus.pending),
  processing('En cours', OnlineStatus.processing),
  succeeded('Réussis', OnlineStatus.succeeded),
  failed('Échoués', OnlineStatus.failed),
  expired('Expirés', OnlineStatus.expired),
}

class const PaymentFilters({
  final PaymentStatusFilter status = PaymentStatusFilter.all,
  final PaymentMethod? method,
  final String tenant = '',
  final DateTime? from,
  final DateTime? to,
  final PaymentSort sort = PaymentSort.received,
  final bool descending = true,
}) {
  static const defaults = PaymentFilters();

  static const methods = PaymentMethod.values;

  bool get invalidRange => from != null && to != null && from!.isAfter(to!);

  int get active =>
      (status == PaymentStatusFilter.all ? 0 : 1) +
      (method == null ? 0 : 1) +
      (tenant.trim().isEmpty ? 0 : 1) +
      (from != null || to != null ? 1 : 0) +
      (sort == PaymentSort.received ? 0 : 1) +
      (descending ? 0 : 1);

  PaymentFilters copyWith({
    PaymentStatusFilter? status,
    PaymentMethod? method,
    bool clearMethod = false,
    String? tenant,
    DateTime? from,
    DateTime? to,
    bool clearFrom = false,
    bool clearTo = false,
    PaymentSort? sort,
    bool? descending,
  }) => PaymentFilters(
    status: status ?? this.status,
    method: clearMethod ? null : (method ?? this.method),
    tenant: tenant ?? this.tenant,
    from: clearFrom ? null : (from ?? this.from),
    to: clearTo ? null : (to ?? this.to),
    sort: sort ?? this.sort,
    descending: descending ?? this.descending,
  );

  bool accepts(PaymentListRow row) {
    final payment = row.row.payment;
    if (method != null && payment.method != method) return false;
    final name = tenant.trim().toLowerCase();
    if (name.isNotEmpty && !row.row.tenant.toLowerCase().contains(name)) {
      return false;
    }
    if (invalidRange) return true;
    if (from != null && payment.receivedOn.isBefore(from!)) return false;
    if (to != null && payment.receivedOn.isAfter(to!)) return false;
    return true;
  }

  int compare(PaymentListRow a, PaymentListRow b) {
    final order = switch (sort) {
      PaymentSort.received => a.row.payment.receivedOn.compareTo(
        b.row.payment.receivedOn,
      ),
      PaymentSort.amount => a.row.payment.amount.minor.compareTo(
        b.row.payment.amount.minor,
      ),
    };
    return descending ? -order : order;
  }
}

class const PaymentListRow({
  required final PaymentRow row,
  required final String imputation,
  required final String? installmentId,
}) {}

class const PaymentsData({
  required final List<PaymentListRow> manual,
  required final List<OnlinePaymentRow> online,
  required final bool truncated,
  required final bool directoryFailed,
}) {}

class const PaymentSum({required final Money total}) {
  static PaymentSum? of(Iterable<Money> amounts) {
    final list = amounts.toList();
    if (list.isEmpty) return null;
    final currency = list.first.currency;
    if (list.any((money) => money.currency != currency)) return null;
    return PaymentSum(
      total: Money(list.fold(0, (sum, money) => sum + money.minor), currency),
    );
  }
}

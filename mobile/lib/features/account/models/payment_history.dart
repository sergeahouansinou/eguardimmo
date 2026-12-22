import '../../../core/models/money.dart';
import '../../tenant/models/online_payment.dart';

/// Groupes de statuts du filtre de la planche 49.
enum PaymentFilter(
  final String label,
  final Set<OnlinePaymentStatus> statuses,
) {
  all('Tous', {}),
  succeeded('Réussis', {OnlinePaymentStatus.succeeded}),
  live('En cours', {
    OnlinePaymentStatus.processing,
    OnlinePaymentStatus.pending,
  }),
  failed('Échoués', {
    OnlinePaymentStatus.failed,
    OnlinePaymentStatus.cancelled,
    OnlinePaymentStatus.expired,
  });

  bool accepts(OnlinePaymentStatus status) =>
      statuses.isEmpty || statuses.contains(status);
}

/// Un paiement en ligne et le bail qu'il règle : [title] et [place] viennent
/// des échéances et du bail rattachés.
class const PaymentEntry({
  required final OnlinePayment payment,
  required final String title,
  required final String place,
}) {}

class const PaymentHistory({required final List<PaymentEntry> entries}) {
  List<PaymentEntry> filtered(PaymentFilter filter) => [
    for (final entry in entries)
      if (filter.accepts(entry.payment.status)) entry,
  ];

  Iterable<Money> paidIn(int year) => [
    for (final entry in entries)
      if (entry.payment.status == OnlinePaymentStatus.succeeded &&
          (entry.payment.confirmedAt ?? entry.payment.createdAt)
                  .toLocal()
                  .year ==
              year)
        entry.payment.amount,
  ];

  Iterable<Money> get inProgress => [
    for (final entry in entries)
      if (entry.payment.status.isLive) entry.payment.amount,
  ];

  String? get currency =>
      entries.isEmpty ? null : entries.first.payment.amount.currency;
}

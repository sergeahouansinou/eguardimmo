import 'package:intl/intl.dart';

import '../../../../core/models/money.dart';
import '../../../../core/utils/formatters.dart';
import 'tenant_rent.dart';

enum ReceiptState(final String label) {
  unpaid('Impayée'),
  paid('Payée'),
  cancelled('Annulée'),
}

enum ReceiptFilter(final String label) {
  all('Toutes'),
  unpaid('Impayées'),
  paid('Payées'),
  cancelled('Annulées'),
}

/// Une quittance vue par l'agence : échéance émise, quel que soit son stade.
class const TenantReceipt(final TenantInstallment installment) {
  String get id => installment.id;

  String get leaseId => installment.leaseId;

  String get number =>
      installment.receipt?.number ??
      installment.notice?.number ??
      installment.leaseReference;

  String get label {
    final start = installment.periodStart;
    final end = installment.periodEnd;
    if (start.year == end.year && start.month == end.month) {
      return 'Loyer ${DateFormat('MMM yyyy', Formatters.locale).format(start)}';
    }
    String month(DateTime date) =>
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    return 'Régularisation ${month(start)}–${month(end)}';
  }

  Money get amount => installment.total;

  Money get outstanding => switch (state) {
    ReceiptState.paid => Money(0, amount.currency),
    _ => installment.outstanding ?? amount,
  };

  ReceiptState get state => switch (installment.status) {
    InstallmentStatus.cancelled => ReceiptState.cancelled,
    InstallmentStatus.paid => ReceiptState.paid,
    _ => ReceiptState.unpaid,
  };

  bool get hasReceipt => installment.receipt != null;
}

class const TenantFinances({
  required final Money total,
  required final Money paid,
  required final Money unpaid,
}) {}

abstract final class TenantReceipts() {
  static List<TenantReceipt> of(List<TenantInstallment> installments) => [
    for (final installment in installments)
      if (installment.status != InstallmentStatus.upcoming)
        TenantReceipt(installment),
  ];

  static List<TenantReceipt> filtered(
    List<TenantReceipt> receipts,
    ReceiptFilter filter,
  ) => [
    for (final receipt in receipts)
      if (switch (filter) {
        ReceiptFilter.all => true,
        ReceiptFilter.unpaid => receipt.state == ReceiptState.unpaid,
        ReceiptFilter.paid => receipt.state == ReceiptState.paid,
        ReceiptFilter.cancelled => receipt.state == ReceiptState.cancelled,
      })
        receipt,
  ];

  static TenantFinances finances(
    List<TenantReceipt> receipts,
    String currency,
  ) {
    var total = 0;
    var unpaid = 0;
    for (final receipt in receipts) {
      if (receipt.state == ReceiptState.cancelled) continue;
      total += receipt.amount.minor;
      unpaid += receipt.outstanding.minor;
    }
    return TenantFinances(
      total: Money(total, currency),
      paid: Money(total - unpaid, currency),
      unpaid: Money(unpaid, currency),
    );
  }
}

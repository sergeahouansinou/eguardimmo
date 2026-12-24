import '../../../../core/models/money.dart';
import 'debt_row.dart';

/// Impayés qui n'ont pas de dossier de recouvrement en cours.
class const UncasedDebts({
  required final int tenants,
  required final Money total,
}) {
  factory UncasedDebts.of(DebtBook book) {
    final rows = [
      for (final row in book.rows)
        if (!_inActiveCase(row.recoveryCase)) row,
    ];
    return UncasedDebts(
      tenants: {for (final row in rows) row.partyId}.length,
      total: Money(
        rows.fold<int>(0, (sum, row) => sum + row.outstanding.minor),
        book.summary.total.currency,
      ),
    );
  }

  static bool _inActiveCase(DebtCaseRef? ref) =>
      ref != null && ref.closedOn == null && (ref.status?.isActive ?? true);
}

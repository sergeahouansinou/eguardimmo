import '../../../../../core/models/money.dart';
import 'ledger_row.dart';

/// Lignes affichées et totaux de ces lignes : sommes des montants du serveur,
/// sans recalcul de soldes.
class const LedgerView({
  required final List<LedgerRow> rows,
  required final Money debit,
  required final Money credit,
}) {
  factory LedgerView.of(Iterable<LedgerRow> rows, String currency) {
    final shown = rows.toList();
    return LedgerView(
      rows: shown,
      debit: Money(
        shown.fold(0, (sum, row) => sum + row.line.debit.minor),
        currency,
      ),
      credit: Money(
        shown.fold(0, (sum, row) => sum + row.line.credit.minor),
        currency,
      ),
    );
  }

  Money get balance => Money(debit.minor - credit.minor, debit.currency);
}

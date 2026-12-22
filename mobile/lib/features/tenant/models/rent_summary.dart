import '../../../core/models/money.dart';
import 'installment.dart';

/// Montants d'une liste d'échéances, regroupés par devise : jamais de somme
/// entre deux devises.
class const RentSummary({
  required final List<Money> called,
  required final List<Money> paid,
  required final List<Money> outstanding,
  required final int openCount,
}) {
  factory RentSummary.of(List<Installment> installments) {
    final called = <String, int>{};
    final paid = <String, int>{};
    final outstanding = <String, int>{};
    var open = 0;
    for (final i in installments) {
      called.update(
        i.total.currency,
        (v) => v + i.total.minor,
        ifAbsent: () => i.total.minor,
      );
      final done = i.isOpen ? i.paid?.minor ?? 0 : i.total.minor;
      paid.update(i.total.currency, (v) => v + done, ifAbsent: () => done);
      if (i.isOpen) {
        open++;
        final rest = i.outstanding;
        if (rest != null && rest.minor > 0) {
          outstanding.update(
            rest.currency,
            (v) => v + rest.minor,
            ifAbsent: () => rest.minor,
          );
        }
      }
    }
    List<Money> list(Map<String, int> map) => [
      for (final MapEntry(:key, :value) in map.entries) Money(value, key),
    ];
    return RentSummary(
      called: list(called),
      paid: list(paid),
      outstanding: list(outstanding),
      openCount: open,
    );
  }

  static String text(List<Money> amounts) =>
      amounts.isEmpty ? '—' : amounts.map((m) => m.text).join(' · ');
}

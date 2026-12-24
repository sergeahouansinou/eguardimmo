import 'installment.dart';

enum PlanKind(final String label) {
  settled('soldée'),
  partial('partielle'),
  advance('avance'),
}

class const PlanLine({
  required final Installment? installment,
  required final int minor,
  required final PlanKind kind,
}) {}

abstract final class PaymentPlan() {
  static const shownLines = 4;

  static List<PlanLine> of(List<Installment> open, int amountMinor) {
    final ordered = [...open]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final lines = <PlanLine>[];
    var remaining = amountMinor;
    for (final item in ordered) {
      if (remaining <= 0) break;
      final due = item.outstanding?.minor ?? 0;
      if (due <= 0) continue;
      final share = remaining < due ? remaining : due;
      lines.add(
        PlanLine(
          installment: item,
          minor: share,
          kind: share == due ? PlanKind.settled : PlanKind.partial,
        ),
      );
      remaining -= share;
    }
    if (remaining > 0) {
      lines.add(
        PlanLine(installment: null, minor: remaining, kind: PlanKind.advance),
      );
    }
    return lines;
  }
}

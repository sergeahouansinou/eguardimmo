import '../../../core/models/money.dart';
import '../../../core/utils/formatters.dart';
import '../../spaces/formatting/sp_dates.dart';
import 'installment.dart';
import 'tenant_lease.dart';

/// Un bail tel que la liste « Mes biens » l'affiche : le bail et ce que les
/// échéances en disent (loyer courant, reste dû et sa date).
class const LeaseEntry({
  required final TenantLease lease,
  final Money? rent,
  final Money? remaining,
  final DateTime? dueOn,
}) {
  static List<LeaseEntry> build(
    List<TenantLease> leases,
    List<Installment> installments,
  ) {
    return [
      for (final lease in leases)
        () {
          final own = installments.where((i) => i.lease.id == lease.id).toList()
            ..sort((a, b) => b.periodStart.compareTo(a.periodStart));
          final open = own.where((i) => i.isOpen).toList()
            ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
          final owed = open.where((i) => (i.outstanding?.minor ?? 0) > 0);
          final first = owed.firstOrNull;
          final currency = first?.outstanding?.currency;
          final remaining = currency == null
              ? null
              : Money(
                  owed
                      .where((i) => i.outstanding!.currency == currency)
                      .fold(0, (sum, i) => sum + i.outstanding!.minor),
                  currency,
                );
          return LeaseEntry(
            lease: lease,
            rent: own.firstOrNull?.rent,
            remaining: remaining,
            dueOn: first?.dueDate,
          );
        }(),
    ];
  }

  String get title {
    final unit = lease.mainUnit;
    if (unit == null) return lease.reference;
    return '${unit.typeLabel} · ${unit.propertyName}';
  }

  String get address => lease.mainUnit?.address.oneLine ?? '';

  List<String> get facts {
    final unit = lease.mainUnit;
    if (unit == null) return const [];
    return [
      if (unit.surfaceHundredths case final surface?)
        Formatters.surface(surface),
      if (unit.floor case final floor?) _floorLabel(floor),
    ];
  }

  String get dates {
    final start = 'Du ${SpDates.full(lease.startsOn)}';
    final end = lease.endDate;
    if (end == null) return start;
    return switch (lease.phase) {
      LeasePhase.notice => '$start · départ le ${SpDates.full(end)}',
      _ => '$start au ${SpDates.full(end)}',
    };
  }

  static String _floorLabel(int floor) => switch (floor) {
    < 0 => 'Sous-sol',
    0 => 'Rez-de-chaussée',
    1 => '1er étage',
    _ => '${floor}e étage',
  };
}

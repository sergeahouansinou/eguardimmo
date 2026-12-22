import '../../../../../core/models/money.dart';
import 'installment.dart';
import 'lease_info.dart';
import 'rent_enums.dart';
import 'rent_rows.dart';

enum InstallmentsTab(final String label) {
  ordinary('Ordinaires'),
  recurring('Récurrentes'),
}

enum QuickStatus(final String label, final String? status, final bool overdue) {
  all('Tous', null, false),
  upcoming('À venir', 'upcoming', false),
  issued('Impayée', 'issued', false),
  partiallyPaid('Partielle', 'partially_paid', false),
  late('En retard', null, true),
  paid('Payée', 'paid', false),
  cancelled('Annulée', 'cancelled', false),
}

enum SeriesFilter(final String label) {
  all('Tous'),
  running('En cours'),
  stopped('Arrêtées'),
}

enum InstallmentKind(final String label) {
  all('Toutes'),
  periodic('Périodiques'),
  adjustment('Régularisations'),
}

enum InstallmentSort(final String label) {
  due('Échéance'),
  total('Montant total'),
  created('Création'),
}

class const InstallmentFilters({
  final InstallmentKind kind = InstallmentKind.all,
  final DateTime? from,
  final DateTime? to,
  final InstallmentSort sort = InstallmentSort.due,
  final bool descending = true,
}) {
  static const defaults = InstallmentFilters();

  bool get invalidRange => from != null && to != null && from!.isAfter(to!);

  int get active =>
      (kind == InstallmentKind.all ? 0 : 1) +
      (from != null || to != null ? 1 : 0) +
      (sort != InstallmentSort.due || !descending ? 1 : 0);

  InstallmentFilters copyWith({
    InstallmentKind? kind,
    InstallmentSort? sort,
    bool? descending,
    DateTime? from,
    DateTime? to,
    bool clearFrom = false,
    bool clearTo = false,
  }) => InstallmentFilters(
    kind: kind ?? this.kind,
    from: clearFrom ? null : (from ?? this.from),
    to: clearTo ? null : (to ?? this.to),
    sort: sort ?? this.sort,
    descending: descending ?? this.descending,
  );

  bool accepts(Installment item) => switch (kind) {
    InstallmentKind.all => true,
    InstallmentKind.periodic => !item.isAdjustment,
    InstallmentKind.adjustment => item.isAdjustment,
  };

  int compare(InstallmentRow a, InstallmentRow b) {
    final order = switch (sort) {
      InstallmentSort.due => a.installment.dueDate.compareTo(
        b.installment.dueDate,
      ),
      InstallmentSort.total => a.installment.total.minor.compareTo(
        b.installment.total.minor,
      ),
      InstallmentSort.created => a.installment.id.compareTo(b.installment.id),
    };
    return descending ? -order : order;
  }
}

class const InstallmentTotals({
  required final int billed,
  required final int collected,
  required final int unpaid,
  required final String currency,
}) {
  static InstallmentTotals? of(Iterable<InstallmentRow> rows) {
    final live = [
      for (final row in rows)
        if (row.installment.status != InstallmentStatus.cancelled) row,
    ];
    if (live.isEmpty) return null;
    final currency = live.first.installment.total.currency;
    if (live.any((row) => row.installment.total.currency != currency)) {
      return null;
    }
    var billed = 0;
    var collected = 0;
    var unpaid = 0;
    for (final row in live) {
      final item = row.installment;
      billed += item.total.minor;
      final outstanding = item.outstanding?.minor;
      if (outstanding != null) {
        collected += item.total.minor - outstanding;
        if (item.status.isOpen) unpaid += outstanding;
      }
    }
    return InstallmentTotals(
      billed: billed,
      collected: collected,
      unpaid: unpaid,
      currency: currency,
    );
  }
}

class const InstallmentsData({
  required final List<InstallmentRow> rows,
  required final List<SeriesRow> series,
  required final bool truncated,
  required final bool directoryFailed,
}) {}

class const SeriesRow({
  required final LeaseInfo lease,
  required final int generated,
  required final DateTime? next,
  required final Money? perPeriod,
}) {
  bool get stopped => lease.isEnded;
}

List<SeriesRow> buildSeries(
  Iterable<LeaseInfo> leases,
  List<Installment> installments,
  DateTime today,
) {
  final byLease = <String, List<Installment>>{};
  for (final item in installments) {
    if (!item.isAdjustment) (byLease[item.leaseId] ??= []).add(item);
  }
  return [
    for (final lease in leases)
      if (byLease.containsKey(lease.id) || !lease.isEnded)
        _seriesOf(lease, byLease[lease.id] ?? const [], today),
  ];
}

SeriesRow _seriesOf(LeaseInfo lease, List<Installment> items, DateTime today) {
  final live = [
    for (final item in items)
      if (item.status != InstallmentStatus.cancelled) item,
  ]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  final upcoming = live.where((item) => !item.dueDate.isBefore(today));
  return SeriesRow(
    lease: lease,
    generated: items.length,
    next: upcoming.isEmpty ? null : upcoming.first.dueDate,
    perPeriod: live.isEmpty ? null : live.last.total,
  );
}

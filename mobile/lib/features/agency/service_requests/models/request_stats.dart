import '../../models/agency_intervention.dart';
import 'request_enums.dart';
import 'service_request.dart';

class const NatureCount({
  required final String label,
  required final int count,
});

/// Indicateurs de l'onglet Stats : calculés sur la liste lue, sans appel dédié.
class const RequestStats({
  required final int reported,
  required final int inProgress,
  required final int completed,
  required final int? resolutionRate,
  required final double? averageDays,
  required final int thisMonth,
  required final int previousMonth,
  required final List<NatureCount> byNature,
}) {
  factory RequestStats.of(ServiceRequestsData data, DateTime today) {
    final items = data.items;
    final resolved = items.where((r) => r.status.isResolved).toList();
    final handled = items.where(
      (r) =>
          r.status != InterventionStatus.declined &&
          r.status != InterventionStatus.cancelled,
    );
    final durations = [
      for (final r in resolved)
        if (r.completedOn != null)
          r.completedOn!.difference(r.reportedOn).inDays,
    ];
    final month = DateTime(today.year, today.month);
    final previous = DateTime(today.year, today.month - 1);
    int inMonth(DateTime start) => items
        .where(
          (r) =>
              r.reportedOn.year == start.year &&
              r.reportedOn.month == start.month,
        )
        .length;
    final counts = <String, int>{};
    for (final request in items) {
      final label = data.natureOf(request) ?? 'Autre';
      counts[label] = (counts[label] ?? 0) + 1;
    }
    final byNature = [
      for (final entry in counts.entries)
        NatureCount(label: entry.key, count: entry.value),
    ]..sort((a, b) => b.count.compareTo(a.count));
    final handledCount = handled.length;
    return RequestStats(
      reported: items
          .where((r) => r.status == InterventionStatus.reported)
          .length,
      inProgress: items
          .where((r) => RequestFilter.inProgress.statuses.contains(r.status))
          .length,
      completed: items
          .where((r) => RequestFilter.completed.statuses.contains(r.status))
          .length,
      resolutionRate: handledCount == 0
          ? null
          : (resolved.length * 100 / handledCount).round(),
      averageDays: durations.isEmpty
          ? null
          : durations.reduce((a, b) => a + b) / durations.length,
      thisMonth: inMonth(month),
      previousMonth: inMonth(previous),
      byNature: byNature,
    );
  }
}

import 'case_phase.dart';
import 'case_summary.dart';
import 'recovery_enums.dart';

enum CaseStatusFilter(final String label) {
  all('Tous'),
  active('Actifs'),
  plan('Plan d’apurement'),
  closed('Clôturés'),
  uncollectible('Irrécouvrables');

  bool accepts(CaseStatus status) => switch (this) {
    all => true,
    active => status.isActive,
    plan => status == CaseStatus.inPlan,
    closed => status == CaseStatus.closed,
    uncollectible => status == CaseStatus.uncollectible,
  };
}

class const CaseFilter({
  final CasePhase? phase,
  final CaseStatusFilter status = CaseStatusFilter.active,
}) {
  bool get isDefault => phase == null && status == CaseStatusFilter.active;

  String get label => [
    ?phase?.label,
    if (status != CaseStatusFilter.active) status.label,
  ].join(' · ');

  CaseFilter copyWith({
    CasePhase? phase,
    bool clearPhase = false,
    CaseStatusFilter? status,
  }) => CaseFilter(
    phase: clearPhase ? null : phase ?? this.phase,
    status: status ?? this.status,
  );

  bool matches(CaseSummary item, String query) {
    final text = query.trim().toLowerCase();
    final haystack = [
      item.recoveryCase.number,
      item.recoveryCase.debtorName ?? '',
      item.recoveryCase.leaseReference ?? '',
    ].join('').toLowerCase();
    return (text.isEmpty || haystack.contains(text)) &&
        (phase == null || item.phase == phase) &&
        status.accepts(item.recoveryCase.status);
  }
}

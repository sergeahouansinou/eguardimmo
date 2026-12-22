import '../../../../core/models/money.dart';
import 'case_phase.dart';
import 'recovery_case.dart';
import 'recovery_enums.dart';

/// Dossier de la liste avec sa phase et son nombre d'actions, déduits de ses
/// diligences (l'API de liste ne les donne pas).
class const CaseSummary({
  required final RecoveryCase recoveryCase,
  required final CasePhase phase,
  required final int actsCount,
}) {}

class const CaseOverview({
  required final int open,
  required final int plans,
  required final int notices,
  required final int litigations,
  final Money? due,
  final int? averageDays,
}) {
  factory CaseOverview.of(List<CaseSummary> cases, DateTime today) {
    final active = [
      for (final item in cases)
        if (item.recoveryCase.status.isActive) item,
    ];
    final first = cases.firstOrNull?.recoveryCase.outstanding;
    final ages = [
      for (final item in active) _days(item.recoveryCase.openedOn, today),
    ];
    return CaseOverview(
      open: active.length,
      plans: cases
          .where((item) => item.recoveryCase.status == CaseStatus.inPlan)
          .length,
      notices: active
          .where((item) => item.phase == CasePhase.formalNotice)
          .length,
      litigations: active
          .where((item) => item.phase == CasePhase.litigation)
          .length,
      due: first == null
          ? null
          : Money(
              active.fold<int>(
                0,
                (sum, item) => sum + item.recoveryCase.outstanding.minor,
              ),
              first.currency,
            ),
      averageDays: ages.isEmpty
          ? null
          : (ages.reduce((a, b) => a + b) / ages.length).round(),
    );
  }

  static int _days(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
}

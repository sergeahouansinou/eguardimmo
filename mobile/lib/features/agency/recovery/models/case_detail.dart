import 'case_phase.dart';
import 'recovery_case.dart';
import 'recovery_enums.dart';

class const CaseDetail({
  required final RecoveryCase recoveryCase,
  required final List<RecoveryAct> acts,
  required final List<Bundle> bundles,
}) {
  CasePhase get phase => CasePhase.of([for (final act in acts) act.type]);

  List<RecoveryAct> get history => [...acts]..sort(_newestFirst);

  List<RecoveryAct> get notes => [
    for (final act in history)
      if (act.type == ActType.note) act,
  ];

  static int _newestFirst(RecoveryAct a, RecoveryAct b) {
    final byDay = b.performedOn.compareTo(a.performedOn);
    return byDay != 0 ? byDay : b.createdAt.compareTo(a.createdAt);
  }
}

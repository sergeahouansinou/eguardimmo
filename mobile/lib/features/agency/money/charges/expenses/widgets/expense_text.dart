import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../common/models/charges_enums.dart';

abstract final class ExpenseText() {
  static const approvalTabs = [
    ('all', 'Toutes'),
    ('to_approve', 'À valider'),
    ('to_pay', 'À payer'),
    ('paid', 'Payées'),
  ];

  static String period(DateTime from, DateTime toExclusive) =>
      Formatters.dateRange(from, toExclusive.subtract(const Duration(days: 1)));

  static PillTone stateTone(ExpenseState state) => switch (state) {
    ExpenseState.toApprove => PillTone.warning,
    ExpenseState.toPay => PillTone.info,
    ExpenseState.recorded => PillTone.neutral,
    ExpenseState.paid => PillTone.success,
  };

  static PillTone statusTone(ExpenseStatus status) => switch (status) {
    ExpenseStatus.pendingApproval => PillTone.warning,
    ExpenseStatus.recorded => PillTone.success,
    ExpenseStatus.cancelled => PillTone.neutral,
  };
}

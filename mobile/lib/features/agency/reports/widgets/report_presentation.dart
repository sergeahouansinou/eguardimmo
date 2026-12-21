import '../../../../core/models/money.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/management_report.dart';
import '../models/report_enums.dart';
import '../models/reports_board.dart';

PillTone reportTone(ReportStatus status) => switch (status) {
  ReportStatus.published => PillTone.success,
  ReportStatus.generated => PillTone.info,
  ReportStatus.draft => PillTone.warning,
  ReportStatus.superseded || ReportStatus.discarded => PillTone.neutral,
};

PillTone boardTone(BoardState state) => switch (state) {
  BoardState.published => PillTone.success,
  BoardState.generated => PillTone.info,
  BoardState.draft => PillTone.warning,
  BoardState.toGenerate => PillTone.danger,
};

String reportMandant(ManagementReport report) =>
    report.mandantName ?? 'Mandant (brouillon)';

String reportPeriod(ManagementReport report) =>
    Formatters.dateRange(report.periodStart, report.periodEnd);

String? reportNote(ManagementReport report) {
  if (report.isScheduled) {
    return 'Envoi le ${Formatters.dateTime(report.scheduledFor!.toLocal())}';
  }
  if (report.supersedesId != null) return 'Rectificatif';
  return report.number;
}

String signedAmount(Money amount, LineDirection direction) =>
    '${direction == LineDirection.debit ? '− ' : ''}${amount.text}';

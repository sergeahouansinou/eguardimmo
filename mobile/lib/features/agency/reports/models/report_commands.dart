import '../../../../core/utils/formatters.dart';
import 'report_enums.dart';

enum CreationMode(final String key) {
  draft('draft'),
  generate('generate'),
}

class const NewReportCommand({
  required final ReportPeriodKind periodKind,
  required final DateTime periodStart,
  required final DateTime periodEnd,
  required final List<String> mandantIds,
  required final List<ReportSection> sections,
  required final ReportOptions options,
  required final CreationMode mode,
  final bool notify = true,
}) {
  Map<String, Object?> toJson() => {
    'period_kind': periodKind.key,
    'period_start': Formatters.isoDate(periodStart),
    'period_end': Formatters.isoDate(periodEnd),
    'mandant_ids': mandantIds,
    'sections': [for (final section in sections) section.key],
    'options': options.toJson(),
    'mode': mode.key,
    'notify': notify,
  };

  String get fingerprint =>
      '${periodKind.key}|${Formatters.isoDate(periodStart)}|${Formatters.isoDate(periodEnd)}|${mandantIds.join(',')}|${sections.map((s) => s.key).join(',')}|${options.toJson()}|${mode.key}|$notify';
}

class const UpdateReportCommand({
  required final List<ReportSection> sections,
  required final ReportOptions options,
  required final bool notify,
}) {}

class const OutcomeOfCreation({
  required final String mandantId,
  required final String outcome,
  final String? reportId,
  final String? errorDetail,
}) {
  bool get failed => outcome == 'failed';
}

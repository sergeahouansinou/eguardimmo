import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/management_report.dart';
import '../models/report_commands.dart';
import '../models/report_enums.dart';
import '../services/reports_service.dart';

/// Comptes rendus de l'agence. Le mandant et l'année sont des filtres du
/// serveur ; le statut, le tri et la recherche relèvent de l'affichage.
class ReportsListViewModel(
  final ReportsService _service,
  final String organization, {
  final String? mandantId,
  super.logger,
}) extends AsyncViewModel<ReportsList> with IdempotentWrites<ReportsList> {
  int? _year;
  List<OutcomeOfCreation> _outcomes = const [];

  int? get year => _year;

  List<OutcomeOfCreation> get outcomes => _outcomes;

  @override
  Future<ReportsList> fetch() => _service.reports(
    organization,
    mandantId: mandantId,
    from: _year == null ? null : DateTime(_year!),
    to: _year == null ? null : DateTime(_year!, 12, 31),
  );

  Future<void> selectYear(int? year) {
    if (year == _year) return Future.value();
    _year = year;
    return load(keepPrevious: false);
  }

  static ReportPeriodKind kindOf(DateTime start, DateTime end) {
    final lastDay = DateTime(end.year, end.month + 1, 0).day == end.day;
    if (start.day != 1 || !lastDay) return ReportPeriodKind.custom;
    final months = (end.year - start.year) * 12 + end.month - start.month + 1;
    if (months == 1) return ReportPeriodKind.monthly;
    if (months == 3 && (start.month - 1) % 3 == 0) {
      return ReportPeriodKind.quarterly;
    }
    return ReportPeriodKind.custom;
  }

  /// Crée un brouillon par mandant dû sur la période échue indiquée par le
  /// serveur ; la liste est relue ensuite, jamais complétée localement.
  Future<WriteResult> createDrafts(ReportsDue due) async {
    if (due.mandants.isEmpty) return const WriteIgnored();
    final command = NewReportCommand(
      periodKind: kindOf(due.periodStart, due.periodEnd),
      periodStart: due.periodStart,
      periodEnd: due.periodEnd,
      mandantIds: [for (final mandant in due.mandants) mandant.id]..sort(),
      sections: ReportSection.values,
      options: const ReportOptions(),
      mode: CreationMode.draft,
    );
    final result = await write(
      command.fingerprint,
      (key) async => _outcomes = await _service.create(
        organization,
        command,
        idempotencyKey: key,
      ),
    );
    if (result is WriteDone) await load();
    return result;
  }
}

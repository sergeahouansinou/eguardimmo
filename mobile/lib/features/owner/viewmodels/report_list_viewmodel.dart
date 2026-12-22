import '../../../core/models/money.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/formatters.dart';
import '../models/report_summary.dart';
import '../services/owner_finance_service.dart';
import 'report_filters.dart';

class const ReportYearTotals({
  required final int year,
  required final Money net,
  required final Money fees,
}) {}

class ReportsViewModel(
  final OwnerFinanceService _service,
  final String agencyId, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<List<ReportSummary>> {
  ReportStatusFilter _status = ReportStatusFilter.all;
  ReportReadFilter _read = ReportReadFilter.all;
  ReportWorksFilter _works = ReportWorksFilter.all;
  String _query = '';

  ReportStatusFilter get status => _status;
  ReportReadFilter get read => _read;
  ReportWorksFilter get works => _works;
  String get query => _query;

  List<ReportSummary> get all => state.dataOrNull ?? const [];

  bool get hasActiveFilter =>
      _status != ReportStatusFilter.all ||
      _read != ReportReadFilter.all ||
      _works != ReportWorksFilter.all ||
      _query.trim().isNotEmpty;

  void setStatus(ReportStatusFilter value) => _change(() => _status = value);

  void setRead(ReportReadFilter value) => _change(() => _read = value);

  void setWorks(ReportWorksFilter value) => _change(() => _works = value);

  void setQuery(String value) => _change(() => _query = value);

  void resetFilters() => _change(() {
    _status = ReportStatusFilter.all;
    _read = ReportReadFilter.all;
    _works = ReportWorksFilter.all;
  });

  void _change(void Function() apply) {
    apply();
    notifySafely();
  }

  List<ReportSummary> get visible => [
    for (final report in all)
      if (_matchesStatus(report, _status) &&
          _matchesRead(report) &&
          _matchesWorks(report) &&
          _matchesQuery(report))
        report,
  ];

  int countOf(ReportStatusFilter filter) =>
      all.where((report) => _matchesStatus(report, filter)).length;

  bool _matchesStatus(ReportSummary report, ReportStatusFilter filter) =>
      switch (filter) {
        ReportStatusFilter.all => true,
        ReportStatusFilter.fresh => report.isNew,
        ReportStatusFilter.consulted => !report.isNew && !report.isSuperseded,
        ReportStatusFilter.superseded => report.isSuperseded,
      };

  bool _matchesRead(ReportSummary report) => switch (_read) {
    ReportReadFilter.all => true,
    ReportReadFilter.unread => report.isNew,
    ReportReadFilter.read => !report.isNew,
  };

  bool _matchesWorks(ReportSummary report) => switch (_works) {
    ReportWorksFilter.all => true,
    ReportWorksFilter.withWorks => report.hasWorks,
    ReportWorksFilter.withoutWorks => !report.hasWorks,
  };

  bool _matchesQuery(ReportSummary report) {
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final haystack =
        '${Formatters.monthYear(report.periodStart)} ${report.number}'
            .toLowerCase();
    return haystack.contains(needle);
  }

  String? replacementOf(ReportSummary report) {
    if (!report.isSuperseded) return null;
    for (final other in all) {
      if (other.supersedesId == report.id) return other.number;
    }
    return null;
  }

  ReportYearTotals? get yearTotals {
    final reports = all;
    if (reports.isEmpty) return null;
    final year = clock().year;
    final currency = reports.first.totals.payout.currency;
    var net = 0;
    var fees = 0;
    for (final report in reports) {
      if (report.isSuperseded || report.periodStart.year != year) continue;
      net += report.totals.payout.minor;
      fees += report.totals.fees.minor;
    }
    return ReportYearTotals(
      year: year,
      net: Money(net, currency),
      fees: Money(fees, currency),
    );
  }

  @override
  Future<List<ReportSummary>> fetch() => _service.reports(agencyId);
}

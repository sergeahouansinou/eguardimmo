import '../../../../core/state/async_view_model.dart';
import '../models/report_periods.dart';
import '../models/reports_board.dart';
import '../services/reports_service.dart';

/// Une ligne par mandant couvert sur le mois affiché, qu'un compte rendu
/// existe ou non.
class ReportsBoardViewModel(
  final ReportsService _service,
  final String organization,
  ReportPeriod initialPeriod, {
  super.logger,
}) extends AsyncViewModel<ReportsBoard> {
  this : _period = initialPeriod;

  ReportPeriod _period;

  ReportPeriod get period => _period;

  @override
  Future<ReportsBoard> fetch() =>
      _service.board(organization, _period.start, _period.end);

  Future<void> shift(int months) {
    _period = ReportPeriods.monthContaining(
      DateTime(_period.start.year, _period.start.month + months),
    );
    return load(keepPrevious: false);
  }
}

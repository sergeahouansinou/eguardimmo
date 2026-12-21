import '../../../../core/state/async_view_model.dart';
import '../models/management_report.dart';
import '../services/reports_service.dart';

/// Comptes rendus de l'agence. Le mandant et l'année sont des filtres du
/// serveur ; le statut, le tri et la recherche relèvent de l'affichage.
class ReportsListViewModel(
  final ReportsService _service,
  final String organization, {
  final String? mandantId,
  super.logger,
}) extends AsyncViewModel<ReportsList> {
  int? _year;

  int? get year => _year;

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
}

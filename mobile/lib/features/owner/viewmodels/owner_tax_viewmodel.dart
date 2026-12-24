import 'dart:ui';

import '../models/tax_statement.dart';
import '../services/owner_papers_service.dart';
import 'paper_downloading_viewmodel.dart';

class OwnerTaxViewModel(
  final OwnerPapersService _service,
  final String agencyId, {
  required super.sharer,
  super.logger,
}) extends PaperDownloadingViewModel<TaxOverview> {
  int? _year;
  List<int> _years = const [];

  List<int> get years => _years;

  int? get year => _year;

  Future<void> selectYear(int value) {
    if (value == _year || state.isLoading) return Future.value();
    _year = value;
    return load(keepPrevious: false);
  }

  Future<String?> downloadPdf(TaxStatement statement, {Rect? origin}) =>
      download(
        statement.summary.id,
        () => _service.taxStatementPdf(statement.summary.id),
        fileName: 'Recapitulatif-revenus-fonciers-${statement.incomeYear}.pdf',
        mimeType: 'application/pdf',
        origin: origin,
      );

  @override
  Future<TaxOverview> fetch() async {
    final all = await _service.taxStatements(agencyId);
    final byYear = <int, TaxStatementSummary>{};
    for (final entry in all) {
      final known = byYear[entry.incomeYear];
      if (known == null || (!known.isCurrent && entry.isCurrent)) {
        byYear[entry.incomeYear] = entry;
      }
    }
    final years = byYear.keys.toList()..sort((a, b) => b.compareTo(a));
    _years = years;
    if (years.isEmpty) {
      _year = null;
      return const TaxOverview(years: [], statement: null);
    }
    final requested = _year;
    final chosen = requested != null && years.contains(requested)
        ? requested
        : years.first;
    _year = chosen;
    return TaxOverview(
      years: years,
      statement: await _service.taxStatement(byYear[chosen]!.id),
    );
  }
}

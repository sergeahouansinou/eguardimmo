import '../models/journal_line.dart';
import '../models/line_filters.dart';
import 'accounting_service.dart';

class const CollectedLines({
  required final List<JournalLine> lines,
  required final int total,
}) {
  bool get truncated => lines.length < total;
}

/// Rassemble les lignes d'un filtre page par page pour le CSV. Au-delà du
/// plafond la troncature est annoncée, jamais passée sous silence.
class const LinesExportService(final AccountingService _service) {
  static const pageSize = 100;
  static const maxPages = 50;

  Future<CollectedLines> collect(
    String organization,
    LineFilters filters,
  ) async {
    final lines = <JournalLine>[];
    var total = 0;
    for (var page = 1; page <= maxPages; page++) {
      final result = await _service.lines(
        organization,
        filters,
        page: page,
        perPage: pageSize,
      );
      lines.addAll(result.lines);
      total = result.totals.total;
      if (result.lines.isEmpty || lines.length >= total) break;
    }
    return CollectedLines(lines: lines, total: total);
  }
}

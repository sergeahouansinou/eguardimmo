import '../../../../../core/models/money.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/journal_line.dart';
import '../models/line_filters.dart';
import '../services/accounting_service.dart';
import '../services/ledger_matching_service.dart';
import 'accounting_loader.dart';

class const LinesData({
  required final List<JournalLine> lines,
  required final LineTotals totals,
}) {
  bool get hasMore => totals.hasMoreAfter(lines.length);
}

class const LineSelection({
  required final int count,
  required final Money? debit,
  required final Money? credit,
}) {}

/// Lignes de journal filtrées par le serveur, pages ajoutées à la demande ;
/// la sélection prépare un lettrage que le serveur valide seul.
class LinesViewModel(
  final AccountingService _service,
  final LedgerMatchingService _matching,
  final String organization,
  final String currency, {
  final LineFilters? initial,
  super.logger,
}) extends AccountingLoader<LinesData> with IdempotentWrites<LinesData> {
  late LineFilters _filters = initial ?? LineFilters(currency: currency);
  final Set<String> _selected = {};
  bool _selecting = false;
  bool _loadingMore = false;
  String? _moreFailure;

  LineFilters get filters => _filters;
  bool get loadingMore => _loadingMore;
  bool get selecting => _selecting;
  String? get moreFailure => _moreFailure;
  Set<String> get selectedIds => Set.unmodifiable(_selected);
  bool isSelected(String lineId) => _selected.contains(lineId);

  LineSelection get selection {
    final lines = [
      for (final line in state.dataOrNull?.lines ?? const <JournalLine>[])
        if (_selected.contains(line.id)) line,
    ];
    return LineSelection(
      count: lines.length,
      debit: lines.isEmpty
          ? null
          : lines.fold<Money>(
              Money(0, currency),
              (sum, line) => sum + line.debit,
            ),
      credit: lines.isEmpty
          ? null
          : lines.fold<Money>(
              Money(0, currency),
              (sum, line) => sum + line.credit,
            ),
    );
  }

  @override
  Future<LinesData> fetch() async {
    final page = await _service.lines(organization, _filters);
    _moreFailure = null;
    _selected.clear();
    _selecting = false;
    return LinesData(lines: page.lines, totals: page.totals);
  }

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    if (current == null || !current.hasMore || _loadingMore) return;
    _loadingMore = true;
    _moreFailure = null;
    notifySafely();
    try {
      final page = await _service.lines(
        organization,
        _filters,
        page: current.totals.page + 1,
      );
      replaceData(
        LinesData(
          lines: [...current.lines, ...page.lines],
          totals: page.totals,
        ),
      );
    } on ApiException catch (error) {
      _moreFailure = AccountingLoader.describe(error);
    } on Exception catch (error, stack) {
      logger.error('Chargement des lignes', error: error, stack: stack);
      _moreFailure = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<void> apply(LineFilters filters) {
    _filters = filters;
    return load(keepPrevious: false);
  }

  void toggle(JournalLine line) {
    if (line.match != null) return;
    if (!_selected.remove(line.id)) _selected.add(line.id);
    notifySafely();
  }

  void startSelecting() {
    _selecting = true;
    notifySafely();
  }

  void stopSelecting() {
    _selecting = false;
    _selected.clear();
    notifySafely();
  }

  Future<WriteResult> match() async {
    final ids = _selected.toList()..sort();
    if (ids.length < 2) return const WriteIgnored();
    final result = await write('match|${ids.join(',')}', (key) async {
      await _matching.match(organization, ids, idempotencyKey: key);
    });
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> unmatch(String matchId) async {
    final result = await write(
      'unmatch|$matchId',
      (_) => _matching.unmatch(organization, matchId),
    );
    if (result is WriteDone) await load();
    return result;
  }
}

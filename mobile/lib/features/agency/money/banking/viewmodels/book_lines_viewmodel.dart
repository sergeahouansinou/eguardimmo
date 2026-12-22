import '../../../../../core/state/idempotent_writes.dart';
import '../models/bank_line.dart';
import '../services/reconciliation_service.dart';
import 'banking_viewmodel.dart';

class const BookLinesData({
  required final List<BookLine> items,
  final String? nextCursor,
}) {}

/// Écritures du grand livre proposées pour pointer une ligne de relevé.
class BookLinesViewModel(
  final ReconciliationService _service,
  final String organization,
  final BankLine line, {
  final bool initialSameAmount = true,
  super.logger,
}) extends BankingViewModel<BookLinesData>
    with IdempotentWrites<BookLinesData> {
  final Set<String> _selected = {};
  bool _loadingMore = false;
  late bool _sameAmount = initialSameAmount;

  Set<String> get selected => Set.unmodifiable(_selected);
  bool get loadingMore => _loadingMore;
  bool get sameAmount => _sameAmount;

  Future<void> setSameAmount(bool value) {
    if (value == _sameAmount) return Future.value();
    _sameAmount = value;
    return load(keepPrevious: false);
  }

  int? get _amount => _sameAmount ? line.amount.minor : null;

  @override
  Future<BookLinesData> fetch() async {
    final page = await _service.bookLines(
      organization,
      accountId: line.accountId,
      side: line.direction,
      amount: _amount,
    );
    return BookLinesData(items: page.items, nextCursor: page.nextCursor);
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    notifySafely();
  }

  void toggle(BookLine entry) {
    if (!_selected.remove(entry.lineId)) _selected.add(entry.lineId);
    notifySafely();
  }

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    final cursor = current?.nextCursor;
    if (current == null || cursor == null || _loadingMore) return;
    _loadingMore = true;
    notifySafely();
    try {
      final page = await _service.bookLines(
        organization,
        accountId: line.accountId,
        side: line.direction,
        amount: _amount,
        cursor: cursor,
      );
      replaceData(
        BookLinesData(
          items: [...current.items, ...page.items],
          nextCursor: page.nextCursor,
        ),
      );
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<WriteResult> match() {
    if (_selected.isEmpty) return Future.value(const WriteIgnored());
    final ids = _selected.toList()..sort();
    return write('match|${line.id}|${line.lockVersion}|${ids.join(',')}', (
      key,
    ) async {
      await _service.matchLine(
        organization,
        line.id,
        journalLineIds: ids,
        lockVersion: line.lockVersion,
        idempotencyKey: key,
      );
    });
  }
}

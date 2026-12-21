import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../models/journal_entry.dart';
import '../services/accounting_service.dart';
import 'accounting_loader.dart';

/// Journal des écritures : filtres envoyés au serveur, pages par curseur
/// ajoutées à la demande (jamais tronquées en silence).
class EntriesViewModel(
  final AccountingService _service,
  final String organization, {
  final String? lease,
  super.logger,
}) extends AccountingLoader<List<JournalEntry>> {
  String? _journal;
  DateTime? _from;
  DateTime? _to;
  String? _nextCursor;
  bool _loadingMore = false;
  String? _moreFailure;

  String? get journal => _journal;
  DateTime? get from => _from;
  DateTime? get to => _to;
  bool get hasMore => _nextCursor != null;
  bool get loadingMore => _loadingMore;
  String? get moreFailure => _moreFailure;

  @override
  Future<List<JournalEntry>> fetch() async {
    final page = await _page(null);
    _nextCursor = page.nextCursor;
    _moreFailure = null;
    return page.items;
  }

  Future<void> loadMore() async {
    final cursor = _nextCursor;
    final current = state.dataOrNull;
    if (cursor == null || current == null || _loadingMore) return;
    _loadingMore = true;
    _moreFailure = null;
    notifySafely();
    try {
      final page = await _page(cursor);
      _nextCursor = page.nextCursor;
      replaceData([...current, ...page.items]);
    } on ApiException catch (error) {
      _moreFailure = AccountingLoader.describe(error);
    } on Exception catch (error, stack) {
      logger.error('Chargement des écritures', error: error, stack: stack);
      _moreFailure = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<void> filter({String? journal, DateTime? from, DateTime? to}) {
    _journal = journal;
    _from = from;
    _to = to;
    return load(keepPrevious: false);
  }

  Future<CursorPage<JournalEntry>> _page(String? cursor) => _service.entries(
    organization,
    journal: _journal,
    lease: lease,
    from: _from,
    to: _to,
    cursor: cursor,
  );
}

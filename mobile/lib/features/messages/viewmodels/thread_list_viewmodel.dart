import '../../../core/services/api_exception.dart';
import '../../../core/state/list_page.dart';
import '../../../core/state/polled_list_viewmodel.dart';
import '../../../core/utils/api_error_text.dart';
import '../models/messaging_scope.dart';
import '../models/team_recipient.dart';
import '../models/thread.dart';
import '../services/threads_service.dart';

/// Boîte de conversations du profil actif, interrogée toutes les 30 s tant
/// que l'écran est visible (ADR 0033, décision 3). L'équipe d'une
/// organisation y ajoute la recherche et les compteurs de non lus.
class ThreadListViewModel(final ThreadsService _service, {super.logger})
    extends PolledListViewModel<ThreadSummary> {
  MessagingScope? _scope;
  ThreadKind? _kind;
  ThreadFilter _filter = ThreadFilter.all;
  String _search = '';
  UnreadCounts? _unread;

  MessagingScope? get scope => _scope;
  ThreadKind? get kind => _kind;
  ThreadFilter get filter => _filter;
  String get search => _search;
  bool get searching => _search.isNotEmpty;
  UnreadCounts? get unread => _unread;

  ThreadsEndpoint? get endpoint {
    final scope = _scope;
    return scope == null ? null : ThreadsEndpoint(scope, kind: _kind);
  }

  @override
  bool get enabled => _scope != null;

  void useScope(MessagingScope? scope) {
    if (scope?.key == _scope?.key) return;
    _scope = scope;
    _kind = scope?.kinds.firstOrNull;
    _filter = ThreadFilter.all;
    _search = '';
    _unread = null;
    resetContext();
  }

  @override
  void resetForKeyChange() {
    super.resetForKeyChange();
    _kind = _scope?.kinds.firstOrNull;
    _filter = ThreadFilter.all;
    _search = '';
    _unread = null;
  }

  Future<void> selectKind(ThreadKind kind) async {
    if (kind == _kind) return;
    _kind = kind;
    await load(keepPrevious: false);
  }

  Future<void> selectFilter(ThreadFilter filter) async {
    if (filter == _filter) return;
    _filter = filter;
    await load(keepPrevious: false);
  }

  Future<void> setSearch(String query) async {
    final clean = query.trim();
    if (clean == _search) return;
    _search = clean;
    await load(keepPrevious: false);
  }

  /// Marque lu ou non lu, archive ou désarchive un fil, puis recharge la
  /// boîte. Renvoie le message d'échec, `null` quand c'est fait.
  Future<String?> updateState(
    ThreadSummary thread, {
    bool? read,
    bool? archived,
  }) async {
    final target = endpoint;
    if (target == null) return 'Boîte indisponible pour ce profil.';
    try {
      await _service.setState(
        target,
        thread.id,
        read: read,
        archived: archived,
      );
    } on ApiException catch (error) {
      return ApiErrorText.of(error);
    }
    await load();
    return null;
  }

  @override
  Future<ListPage<ThreadSummary>> fetchPage(String? cursor) async {
    final target = endpoint!;
    if (cursor != null || !target.scope.isStaff) return _page(target, cursor);
    final counting = _refreshUnread(target);
    final page = await _page(target, cursor);
    await counting;
    return page;
  }

  Future<ListPage<ThreadSummary>> _page(
    ThreadsEndpoint target,
    String? cursor,
  ) => searching && target.scope.isStaff && _kind != ThreadKind.internal
      ? _service.search(target, query: _search, cursor: cursor)
      : _service.list(target, filter: _filter, cursor: cursor, search: _search);

  /// Les pastilles sont un confort : leur échec est journalisé, la boîte
  /// reste lisible.
  Future<void> _refreshUnread(ThreadsEndpoint target) async {
    try {
      _unread = await _service.unread(target);
    } on Exception catch (error) {
      logger.warning('Compteurs de non lus indisponibles', error: error);
    }
  }

  @override
  String idOf(ThreadSummary item) => item.id;

  @override
  DateTime sortKey(ThreadSummary item) => item.lastMessageAt;
}

import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/state/idempotent_writes.dart';
import '../../../core/utils/api_error_text.dart';
import '../models/app_notification.dart';
import '../services/notifications_service.dart';

class NotificationsViewModel(
  final NotificationsService _service, {
  super.logger,
}) extends AsyncViewModel<List<AppNotification>> {
  bool _unreadOnly = false;
  String? _cursor;
  bool _loadingMore = false;
  String? _actionError;

  bool get unreadOnly => _unreadOnly;
  bool get hasMore => _cursor != null;
  bool get loadingMore => _loadingMore;
  String? get actionError => _actionError;

  @override
  Future<List<AppNotification>> fetch() async {
    final page = await _service.list(unreadOnly: _unreadOnly);
    _cursor = page.nextCursor;
    return page.items;
  }

  Future<void> showUnreadOnly(bool value) {
    if (value == _unreadOnly) return Future.value();
    _unreadOnly = value;
    return load(keepPrevious: false);
  }

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    final cursor = _cursor;
    if (current == null || cursor == null || _loadingMore) return;
    _loadingMore = true;
    _actionError = null;
    notifySafely();
    try {
      final page = await _service.list(unreadOnly: _unreadOnly, cursor: cursor);
      _cursor = page.nextCursor;
      replaceData([...current, ...page.items]);
    } on ApiException catch (error) {
      _actionError = ApiErrorText.of(error);
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<WriteResult> markRead(AppNotification notification) async {
    if (!notification.unread) return const WriteDone();
    try {
      final updated = await _service.markRead(notification.id);
      final current = state.dataOrNull;
      if (current != null) {
        replaceData([
          for (final item in current) item.id == updated.id ? updated : item,
        ]);
      }
      return const WriteDone();
    } on ApiException catch (error) {
      return WriteRefused(ApiErrorText.of(error), status: error.statusCode);
    }
  }

  Future<WriteResult> markAllRead() async {
    try {
      await _service.markAllRead();
      await load();
      return const WriteDone();
    } on ApiException catch (error) {
      return WriteRefused(ApiErrorText.of(error), status: error.statusCode);
    }
  }
}

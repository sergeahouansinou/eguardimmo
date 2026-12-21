import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/list_page.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/activity_entry.dart';
import '../services/activity_service.dart';

class ActivityViewModel(
  final ActivityService _service,
  final AppClock _clock,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<ActivityEntry>> {
  static const forbiddenCode = 'role_forbidden';
  static const forbiddenMessage = 'Réservé aux titulaires et administrateurs.';

  ActivityGroup _group = ActivityGroup.all;
  ActivityPeriod _period = ActivityPeriod.all;
  String? _cursor;
  bool _loadingMore = false;
  bool _forbidden = false;
  String? _actionError;

  ActivityGroup get group => _group;
  ActivityPeriod get period => _period;
  bool get hasMore => _cursor != null;
  bool get loadingMore => _loadingMore;
  bool get forbidden => _forbidden;
  String? get actionError => _actionError;

  @override
  String messageFor(ApiException error) =>
      error.code == forbiddenCode ? forbiddenMessage : error.message;

  @override
  Future<List<ActivityEntry>> fetch() async {
    _forbidden = false;
    try {
      final page = await _fetchPage(null);
      _cursor = page.nextCursor;
      return page.items;
    } on ApiException catch (error) {
      _forbidden = error.code == forbiddenCode;
      rethrow;
    }
  }

  Future<void> selectGroup(ActivityGroup value) {
    if (value == _group) return Future.value();
    _group = value;
    return load(keepPrevious: false);
  }

  Future<void> selectPeriod(ActivityPeriod value) {
    if (value == _period) return Future.value();
    _period = value;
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
      final page = await _fetchPage(cursor);
      _cursor = page.nextCursor;
      replaceData([...current, ...page.items]);
    } on ApiException catch (error) {
      _actionError = ApiErrorText.of(error);
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<ListPage<ActivityEntry>> _fetchPage(String? cursor) {
    final days = _period.days;
    final today = _clock.now();
    return _service.list(
      organization,
      group: _group,
      from: days == null ? null : today.subtract(Duration(days: days)),
      to: days == null ? null : today.add(const Duration(days: 1)),
      cursor: cursor,
    );
  }
}

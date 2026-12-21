import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/visit_occurrence.dart';
import '../services/visits_service.dart';

enum AgendaDirection() {
  upcoming,
  past,
}

class const VisitAgenda({
  required final List<VisitOccurrence> items,
  required final DateTime from,
  required final DateTime to,
}) {}

class VisitsAgendaViewModel(
  final VisitsService _service,
  final String organization,
  final AppClock _clock, {
  required final AgendaDirection direction,
  super.logger,
}) extends AsyncViewModel<VisitAgenda> {
  String? _propertyId;
  String? _propertyName;
  bool _loadingMore = false;
  String? _moreFailure;
  int _epoch = 0;

  String? get propertyId => _propertyId;
  String? get propertyName => _propertyName;
  bool get loadingMore => _loadingMore;
  String? get moreFailure => _moreFailure;

  DateTime get today {
    final now = _clock.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  Future<VisitAgenda> fetch() async {
    _epoch++;
    _moreFailure = null;
    final start = today;
    final (from, to) = direction == AgendaDirection.upcoming
        ? (start, _shift(start, VisitsService.maxWindowDays))
        : (_shift(start, -VisitsService.maxWindowDays), start);
    final items = await _service.window(
      organization,
      from: from,
      to: to,
      propertyId: _propertyId,
    );
    return VisitAgenda(items: _sorted(items), from: from, to: to);
  }

  Future<void> setProperty(String? id, String? name) {
    if (id == _propertyId) return Future.value();
    _propertyId = id;
    _propertyName = name;
    return load(keepPrevious: false);
  }

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    if (current == null || _loadingMore) return;
    final epoch = _epoch;
    _loadingMore = true;
    _moreFailure = null;
    notifySafely();
    try {
      final (from, to) = direction == AgendaDirection.upcoming
          ? (current.to, _shift(current.to, VisitsService.maxWindowDays))
          : (_shift(current.from, -VisitsService.maxWindowDays), current.from);
      final fetched = await _service.window(
        organization,
        from: from,
        to: to,
        propertyId: _propertyId,
      );
      if (epoch != _epoch) return;
      final merged = {
        for (final item in [...current.items, ...fetched]) item.key: item,
      };
      replaceData(
        VisitAgenda(
          items: _sorted(merged.values.toList()),
          from: direction == AgendaDirection.past ? from : current.from,
          to: direction == AgendaDirection.upcoming ? to : current.to,
        ),
      );
    } on ApiException catch (error) {
      if (epoch == _epoch) _moreFailure = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Fenêtre suivante illisible', error: error, stack: stack);
      if (epoch == _epoch) _moreFailure = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  static DateTime _shift(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  static List<VisitOccurrence> _sorted(List<VisitOccurrence> items) =>
      items..sort((a, b) => a.compareInTime(b));
}

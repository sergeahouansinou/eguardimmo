import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/analytics_messages.dart';
import '../models/hub_period.dart';

typedef FigureReader<T> = Future<T> Function(String from, String to);

/// Un chiffre du hub Rapports, lu sur la période choisie à l'écran : chaque
/// chiffre garde son propre état, une panne d'un chiffre ne masque pas les
/// autres.
class PeriodFigureViewModel<T>(
  final FigureReader<T> _read,
  final AppClock _clock, {
  final HubPeriod initial = HubPeriod.month,
  super.logger,
}) extends AsyncViewModel<T> {
  this : _period = initial;

  HubPeriod _period;

  HubPeriod get period => _period;

  @override
  Future<T> fetch() {
    final range = _period.range(_clock.now());
    return _read(range.from, range.to);
  }

  @override
  String messageFor(ApiException error) => AnalyticsMessages.read(error);

  Future<void> show(HubPeriod period) {
    if (period == _period && state.dataOrNull != null) return Future.value();
    _period = period;
    return load(keepPrevious: false);
  }
}

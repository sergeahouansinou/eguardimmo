import '../../../../core/services/api_client.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/analytics_messages.dart';
import '../models/analytics_models.dart';
import '../models/analytics_period.dart';
import '../services/analytics_service.dart';

class AnalyticsViewModel(
  final AnalyticsService _service,
  final String organization,
  final AppClock _clock, {
  super.logger,
}) extends AsyncViewModel<AgencyAnalytics> {
  AnalyticsPeriod _period = AnalyticsPeriod.last12;
  String? _mandantId;
  String? _propertyId;
  bool _exporting = false;
  String? _exportError;

  AnalyticsPeriod get period => _period;
  String? get mandantId => _mandantId;
  String? get propertyId => _propertyId;
  bool get exporting => _exporting;
  String? get exportError => _exportError;

  AnalyticsQuery get query {
    final range = _period.range(_clock.now());
    return AnalyticsQuery(
      from: range.from,
      to: range.to,
      mandantId: _mandantId,
      propertyId: _propertyId,
    );
  }

  @override
  Future<AgencyAnalytics> fetch() => _service.analytics(organization, query);

  @override
  String messageFor(ApiException error) => AnalyticsMessages.read(error);

  Future<void> selectPeriod(AnalyticsPeriod period) {
    if (period == _period) return Future.value();
    _period = period;
    return load(keepPrevious: false);
  }

  Future<void> selectMandant(String? id) {
    if (id == _mandantId) return Future.value();
    _mandantId = id;
    return load(keepPrevious: false);
  }

  Future<void> selectProperty(String? id) {
    if (id == _propertyId) return Future.value();
    _propertyId = id;
    return load(keepPrevious: false);
  }

  /// Fichier CSV de la vue affichée ; null si le serveur l'a refusé, le motif
  /// est alors dans [exportError].
  Future<DownloadedFile?> export() async {
    if (_exporting) return null;
    _exporting = true;
    _exportError = null;
    notifySafely();
    try {
      return await _service.export(organization, query);
    } on ApiException catch (error) {
      _exportError = AnalyticsMessages.export(error);
      return null;
    } on Exception catch (error, stack) {
      logger.error('Export impossible', error: error, stack: stack);
      _exportError = AsyncViewModel.genericFailure;
      return null;
    } finally {
      _exporting = false;
      notifySafely();
    }
  }
}

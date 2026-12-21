import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/visit_event.dart';
import '../models/visit_status.dart';
import '../services/visits_service.dart';
import 'guarded_writes.dart';

class VisitViewModel(
  final VisitsService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<VisitDetail> with GuardedWrites {
  ({String key, String? property, String? unit})? _labels;

  @override
  String explain(ApiException error) => PlanningErrors.text(error);

  @override
  Future<VisitDetail> fetch() async {
    final event = await _service.event(organization, id);
    final (property, unit) = await _labelsFor(event);
    return VisitDetail(
      event: event,
      propertyName: property,
      unitReference: unit,
    );
  }

  Future<SaveResult<void>> confirm() => _act(
    (event) => _service.confirm(
      organization,
      event.id,
      lockVersion: event.lockVersion,
    ),
  );

  Future<SaveResult<void>> report(VisitStatus outcome, String text) => _act(
    (event) => _service.report(
      organization,
      event.id,
      lockVersion: event.lockVersion,
      outcome: outcome,
      text: text.trim().isEmpty ? null : text.trim(),
    ),
  );

  Future<SaveResult<void>> cancel() =>
      _act((event) => _service.cancel(organization, event.id));

  Future<SaveResult<void>> _act(
    Future<void> Function(VisitEvent event) send,
  ) async {
    final event = state.dataOrNull?.event;
    if (event == null) return const SaveIgnored<void>();
    final result = await guarded(() => send(event));
    if (result is Saved<void> ||
        (result is SaveRefused<void> && result.status == 409)) {
      await load();
    }
    return result;
  }

  Future<(String?, String?)> _labelsFor(VisitEvent event) async {
    final key = '${event.propertyId}|${event.unitId}';
    if (_labels case final known? when known.key == key) {
      return (known.property, known.unit);
    }
    String? property;
    String? unit;
    try {
      if (event.unitId case final unitId?) {
        final found = await _service.unit(organization, unitId);
        property = found.propertyName;
        unit = found.reference;
      } else if (event.propertyId case final propertyId?) {
        property = await _service.propertyName(organization, propertyId);
      }
    } on ApiException catch (error) {
      logger.warning('Libellé du bien illisible', error: error);
      return (null, null);
    }
    _labels = (key: key, property: property, unit: unit);
    return (property, unit);
  }
}

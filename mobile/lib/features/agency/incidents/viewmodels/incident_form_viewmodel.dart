import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/incident.dart';
import '../models/incident_drafts.dart';
import '../models/incident_enums.dart';
import '../services/incidents_service.dart';

typedef _Snapshot = ({InspectionElement? element, IncidentPriority? priority});

class IncidentFormViewModel(
  final IncidentsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<InspectionElement>>
    with IdempotentWrites<List<InspectionElement>> {
  static const requiredField = 'Ce champ est requis';
  static const repeatMessage = 'Repris du dernier incident.';
  static const noIncidentToRepeat = 'Aucun incident à reprendre.';
  static const noMatchingElement =
      'Le dernier élément signalé ne figure plus dans la liste.';

  InspectionElement? _element;
  IncidentPriority? _priority;
  String _description = '';
  bool _tried = false;
  String? _expressMessage;
  _Snapshot? _undo;

  InspectionElement? get element => _element;
  IncidentPriority? get priority => _priority;
  String? get expressMessage => _expressMessage;

  @override
  Future<List<InspectionElement>> fetch() => _service.elements(organization);

  String? get elementError => _tried && _element == null ? requiredField : null;
  String? get priorityError =>
      _tried && _priority == null ? requiredField : null;
  String? get descriptionError =>
      _tried && _description.trim().isEmpty ? requiredField : null;

  int get missingCount =>
      (_element == null ? 1 : 0) +
      (_priority == null ? 1 : 0) +
      (_description.trim().isEmpty ? 1 : 0);

  void selectElement(InspectionElement value) {
    _element = value;
    notifySafely();
  }

  void selectPriority(IncidentPriority value) {
    _priority = value;
    notifySafely();
  }

  void setDescription(String value) {
    final wasEmpty = _description.trim().isEmpty;
    _description = value;
    if (_tried || wasEmpty != value.trim().isEmpty) notifySafely();
  }

  /// « Dernier » : reprend l'élément et la priorité du dernier incident signalé.
  Future<String?> repeatLast() async {
    final elements = state.dataOrNull;
    if (elements == null) return null;
    final last = await _service.latest(organization);
    if (last == null) return noIncidentToRepeat;
    final match = elements
        .where(
          (item) =>
              item.unitId == last.unitId &&
              item.zone == last.zone &&
              item.element == last.element,
        )
        .firstOrNull;
    if (match == null) return noMatchingElement;
    _undo = (element: _element, priority: _priority);
    _element = match;
    _priority = last.priority;
    _expressMessage = repeatMessage;
    notifySafely();
    return null;
  }

  void undoExpress() {
    final snapshot = _undo;
    if (snapshot == null) return;
    _element = snapshot.element;
    _priority = snapshot.priority;
    _expressMessage = null;
    _undo = null;
    notifySafely();
  }

  Future<WriteResult?> submit() async {
    _tried = true;
    notifySafely();
    final element = _element;
    final priority = _priority;
    if (element == null || priority == null || _description.trim().isEmpty) {
      return null;
    }
    final draft = IncidentDraft(
      element: element,
      priority: priority,
      description: _description,
    );
    return write(draft.toJson().toString(), (key) async {
      await _service.create(organization, draft, clientId: key);
    });
  }
}

import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../maintenance/models/form_references.dart';
import '../../maintenance/services/maintenance_catalog_service.dart';
import '../../maintenance/viewmodels/unit_context_loading.dart';
import '../../models/agency_intervention.dart';
import '../../models/intervention_commands.dart';
import '../../services/agency_maintenance_service.dart';
import '../services/service_requests_service.dart';

typedef _Snapshot = ({NatureTerm? nature, InterventionPriority priority});

class RequestFormViewModel(
  @override final MaintenanceCatalogService catalog,
  final AgencyMaintenanceService _service,
  final ServiceRequestsService _requests,
  @override final String organization, {
  super.logger,
}) extends AsyncViewModel<List<NatureTerm>>
    with
        IdempotentWrites<List<NatureTerm>>,
        UnitContextLoading<List<NatureTerm>> {
  static const unitRequired = 'Lot requis';
  static const natureRequired = 'Nature requise';
  static const titleRequired = 'Titre requis (3 caractères minimum)';
  static const descriptionRequired =
      'Description requise (3 caractères minimum)';
  static const commonAreaUnsupported =
      'Ce lot n’a ni bail ni mandat actif : impossible de viser les parties communes.';
  static const repeatMessage = 'Repris de la dernière demande.';
  static const nothingToRepeat = 'Aucune demande à reprendre.';

  UnitOption? _unit;
  NatureTerm? _nature;
  bool _commonArea = false;
  InterventionPriority _priority = InterventionPriority.normal;
  ReportedUrgency _urgency = ReportedUrgency.normal;
  String _title = '';
  String _description = '';
  String _room = '';
  String _availability = '';
  bool _tried = false;
  String? _expressMessage;
  _Snapshot? _undo;

  UnitOption? get unit => _unit;
  NatureTerm? get nature => _nature;
  bool get commonArea => _commonArea;
  InterventionPriority get priority => _priority;
  ReportedUrgency get urgency => _urgency;
  String? get expressMessage => _expressMessage;

  @override
  Future<List<NatureTerm>> fetch() => catalog.natures(organization);

  bool get _titleOk => _title.trim().length >= 3;
  bool get _descriptionOk => _description.trim().length >= 3;

  String? get unitError => _tried && _unit == null ? unitRequired : null;
  String? get natureError => _tried && _nature == null ? natureRequired : null;
  String? get titleError => _tried && !_titleOk ? titleRequired : null;
  String? get descriptionError =>
      _tried && !_descriptionOk ? descriptionRequired : null;

  int get missingCount =>
      (_unit == null ? 1 : 0) +
      (_nature == null ? 1 : 0) +
      (_titleOk ? 0 : 1) +
      (_descriptionOk ? 0 : 1);

  Future<void> chooseUnit(UnitOption value) async {
    _unit = value;
    notifySafely();
    await selectUnit(value.id);
  }

  void chooseNature(NatureTerm value) {
    _nature = value;
    notifySafely();
  }

  void toggleCommonArea() {
    _commonArea = !_commonArea;
    notifySafely();
  }

  void setPriority(InterventionPriority value) {
    _priority = value;
    notifySafely();
  }

  void setUrgency(ReportedUrgency value) {
    _urgency = value;
    notifySafely();
  }

  void setTitle(String value) => _edit(() => _title = value);

  void setDescription(String value) => _edit(() => _description = value);

  void setRoom(String value) => _room = value;

  void setAvailability(String value) => _availability = value;

  void _edit(void Function() assign) {
    final before = missingCount;
    assign();
    if (_tried || before != missingCount) notifySafely();
  }

  /// « Dernière demande » : reprend la nature et la priorité de la dernière
  /// demande enregistrée.
  Future<String?> repeatLast(List<NatureTerm> natures) async {
    final last = await _requests.latest(organization);
    if (last == null) return nothingToRepeat;
    _undo = (nature: _nature, priority: _priority);
    _nature = natures.where((term) => term.id == last.natureTermId).firstOrNull;
    _priority = last.priority;
    _expressMessage = repeatMessage;
    notifySafely();
    return null;
  }

  void undoExpress() {
    final snapshot = _undo;
    if (snapshot == null) return;
    _nature = snapshot.nature;
    _priority = snapshot.priority;
    _expressMessage = null;
    _undo = null;
    notifySafely();
  }

  Future<WriteResult?> submit() async {
    _tried = true;
    notifySafely();
    final unit = _unit;
    final nature = _nature;
    if (unit == null || nature == null || !_titleOk || !_descriptionOk) {
      return null;
    }
    final context = this.context;
    if (_commonArea && context?.leaseId == null && context?.mandateId == null) {
      return const WriteRefused(commonAreaUnsupported);
    }
    final command = NewIntervention(
      natureTermId: nature.id,
      title: _title.trim(),
      description: _description.trim(),
      unitId: _commonArea ? null : unit.id,
      leaseId: _commonArea ? context?.leaseId : null,
      mandateId: _commonArea && context?.leaseId == null
          ? context?.mandateId
          : null,
      commonArea: _commonArea,
      room: _room.trim(),
      availability: _availability.trim(),
      priority: _priority,
      reportedUrgency: _urgency,
    );
    return write('create|${command.fingerprint}', (key) async {
      await _service.create(organization, command, idempotencyKey: key);
    });
  }
}

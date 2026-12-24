import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../equipment/models/equipment.dart';
import '../../equipment/models/equipment_draft.dart';
import '../../equipment/services/equipment_service.dart';
import '../../maintenance_plans/models/maintenance_plan.dart';
import '../../maintenance_plans/models/plan_draft.dart';
import '../../maintenance_plans/services/maintenance_plans_service.dart';
import '../../models/agency_intervention.dart';
import '../../models/intervention_commands.dart';
import '../../planning/models/planning_member.dart';
import '../../planning/services/planning_lookup_service.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../../services/agency_maintenance_service.dart';
import '../models/form_references.dart';
import '../models/maintenance_new.dart';
import '../services/maintenance_catalog_service.dart';
import '../services/maintenance_references_service.dart';

enum NewField() {
  title,
  description,
  room,
  due,
  name,
  brand,
  model,
  serial,
  installed,
  warranty,
  notes,
  minutes,
}

class MaintenanceNewViewModel(
  final MaintenanceCatalogService _catalog,
  final MaintenanceReferencesService _references,
  final PlanningLookupService _lookup,
  final EquipmentService _equipmentService,
  final MaintenancePlansService _plansService,
  final AgencyMaintenanceService _maintenance,
  final AppClock _clock,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<MaintenanceReferences>
    with IdempotentWrites<MaintenanceReferences> {
  static const requiredText = 'Champ requis';
  static const invalidDate = 'Date au format JJ/MM/AAAA';

  NewKind _kind = NewKind.intervention;
  bool _tried = false;
  final Map<NewField, String> _text = {};
  UnitOption? _unit;
  NatureTerm? _nature;
  Equipment? _equipment;
  PropertyOption? _property;
  EquipmentCategory? _category;
  PlanFrequency? _frequency;
  PlanningMember? _assignee;
  InterventionPriority _priority = InterventionPriority.normal;
  final List<String> _checklist = [];
  String _checklistDraft = '';

  NewKind get kind => _kind;
  UnitOption? get unit => _unit;
  NatureTerm? get nature => _nature;
  Equipment? get equipment => _equipment;
  PropertyOption? get property => _property;
  EquipmentCategory? get category => _category;
  PlanFrequency? get frequency => _frequency;
  PlanningMember? get assignee => _assignee;
  InterventionPriority get priority => _priority;
  List<String> get checklist => List.unmodifiable(_checklist);

  @override
  Future<MaintenanceReferences> fetch() async {
    final members = _lookup.members(organization)..ignore();
    final (natures, units, properties, equipment) = await (
      _catalog.natures(organization),
      _references.units(organization),
      _references.properties(organization),
      _equipmentService.list(organization),
    ).read;
    return MaintenanceReferences(
      natures: natures,
      units: units,
      properties: properties,
      equipment: equipment,
      members: [
        for (final member in await members)
          if (member.isAssignable) member,
      ],
    );
  }

  String text(NewField field) => _text[field] ?? '';

  void selectKind(NewKind value) {
    if (value == _kind) return;
    _kind = value;
    _tried = false;
    _text.clear();
    _unit = null;
    _nature = null;
    _equipment = null;
    _property = null;
    _category = null;
    _frequency = null;
    _assignee = null;
    _priority = InterventionPriority.normal;
    _checklist.clear();
    _checklistDraft = '';
    notifySafely();
  }

  void setText(NewField field, String value) {
    _text[field] = value;
    if (_tried) notifySafely();
  }

  void selectUnit(UnitOption value) => _set(() => _unit = value);
  void selectNature(NatureTerm value) => _set(() => _nature = value);
  void selectEquipment(Equipment value) => _set(() => _equipment = value);
  void selectProperty(PropertyOption value) => _set(() => _property = value);
  void selectCategory(EquipmentCategory value) => _set(() => _category = value);
  void selectFrequency(PlanFrequency value) => _set(() => _frequency = value);
  void selectAssignee(PlanningMember value) => _set(() => _assignee = value);
  void selectPriority(InterventionPriority value) =>
      _set(() => _priority = value);

  void setChecklistDraft(String value) => _checklistDraft = value;

  void addChecklistItem() {
    final item = _checklistDraft.trim();
    if (item.isEmpty) return;
    _checklist.add(item);
    _checklistDraft = '';
    notifySafely();
  }

  void removeChecklistItem(int index) {
    _checklist.removeAt(index);
    notifySafely();
  }

  void _set(void Function() change) {
    change();
    notifySafely();
  }

  String? _minLength(NewField field, int min) =>
      _tried && text(field).trim().length < min
      ? 'Au moins $min caractères'
      : null;

  String? _day(NewField field, {DateTime? notBefore, String? beforeMessage}) {
    final value = text(field).trim();
    if (!_tried || value.isEmpty) return null;
    final day = DayInput.parse(value);
    if (day == null) return invalidDate;
    if (notBefore != null && day.isBefore(notBefore)) return beforeMessage;
    return null;
  }

  DateTime get _today {
    final now = _clock.now();
    return DateTime(now.year, now.month, now.day);
  }

  String? get unitError => _tried && _unit == null ? 'Lot requis' : null;
  String? get natureError =>
      _tried && _nature == null ? 'Nature requise' : null;
  String? get propertyError =>
      _tried && _property == null ? 'Propriété requise' : null;
  String? get equipmentError =>
      _tried && _equipment == null ? 'Équipement requis' : null;

  String? fieldError(NewField field) => switch (field) {
    NewField.title => _minLength(field, 3),
    NewField.description when _kind == NewKind.intervention => _minLength(
      field,
      3,
    ),
    NewField.name => _minLength(field, 2),
    NewField.due => _day(
      field,
      notBefore: _today,
      beforeMessage: 'Aujourd’hui ou plus tard',
    ),
    NewField.installed => _day(field),
    NewField.warranty => _day(
      field,
      notBefore: DayInput.parse(text(NewField.installed)),
      beforeMessage: 'Après la date d’installation',
    ),
    NewField.minutes => _minutesError,
    _ => null,
  };

  String? get _minutesError {
    final value = text(NewField.minutes).trim();
    if (!_tried || value.isEmpty) return null;
    final minutes = int.tryParse(value);
    return minutes == null || minutes < 1 || minutes > 1440
        ? 'Entre 1 et 1440 minutes'
        : null;
  }

  bool get _valid => switch (_kind) {
    NewKind.intervention =>
      _unit != null &&
          _nature != null &&
          fieldError(NewField.title) == null &&
          fieldError(NewField.description) == null &&
          fieldError(NewField.due) == null,
    NewKind.equipment =>
      _property != null &&
          fieldError(NewField.name) == null &&
          fieldError(NewField.installed) == null &&
          fieldError(NewField.warranty) == null,
    NewKind.plan =>
      _equipment != null &&
          fieldError(NewField.title) == null &&
          fieldError(NewField.minutes) == null,
  };

  /// Renvoie `null` tant que le formulaire est incomplet : les erreurs de
  /// champ s'affichent et aucune écriture n'est envoyée.
  Future<WriteResult?> submit() async {
    _tried = true;
    notifySafely();
    if (!_valid) return null;
    return switch (_kind) {
      NewKind.intervention => _createIntervention(),
      NewKind.equipment => _createEquipment(),
      NewKind.plan => _createPlan(),
    };
  }

  Future<WriteResult> _createIntervention() {
    final command = NewIntervention(
      natureTermId: _nature!.id,
      title: text(NewField.title).trim(),
      description: text(NewField.description).trim(),
      unitId: _unit!.id,
      room: text(NewField.room).trim(),
      priority: _priority,
      equipmentId: _equipment?.id,
      dueOn: DayInput.parse(text(NewField.due)),
    );
    return write('intervention|${command.fingerprint}', (key) async {
      await _maintenance.create(organization, command, idempotencyKey: key);
    });
  }

  Future<WriteResult> _createEquipment() {
    final draft = EquipmentDraft(
      propertyId: _property!.id,
      name: text(NewField.name),
      brand: text(NewField.brand),
      model: text(NewField.model),
      serialNumber: text(NewField.serial),
      category: _category,
      installedOn: DayInput.parse(text(NewField.installed)),
      warrantyEndsOn: DayInput.parse(text(NewField.warranty)),
      notes: text(NewField.notes),
    );
    return write('equipment|${draft.fingerprint}', (key) async {
      await _equipmentService.create(organization, draft, idempotencyKey: key);
    });
  }

  Future<WriteResult> _createPlan() {
    final draft = PlanDraft(
      equipmentId: _equipment!.id,
      title: text(NewField.title),
      description: text(NewField.description),
      frequency: _frequency,
      priority: _priority,
      estimatedMinutes: int.tryParse(text(NewField.minutes).trim()),
      assigneeUserId: _assignee?.userId,
      checklist: List.of(_checklist),
    );
    return write('plan|${draft.fingerprint}', (key) async {
      await _plansService.create(organization, draft, idempotencyKey: key);
    });
  }
}

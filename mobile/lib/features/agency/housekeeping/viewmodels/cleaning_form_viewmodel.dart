import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../planning/models/date_input.dart';
import '../../planning/models/planning_member.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../../shared/lookup_models.dart';
import '../models/cleaning_draft.dart';
import '../models/cleaning_lookups.dart';
import '../models/housekeeping_enums.dart';
import '../services/housekeeping_lookup_service.dart';
import '../services/housekeeping_service.dart';

typedef _Snapshot = ({
  PropertyOption? property,
  UnitOption? unit,
  List<UnitOption> units,
  CleaningType type,
  String date,
  PlanningMember? assignee,
});

class CleaningFormViewModel(
  final HousekeepingService _service,
  final HousekeepingLookupService _lookup,
  final AppClock _clock,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<CleaningLookups>
    with IdempotentWrites<CleaningLookups> {
  static const maxDays = 365;
  static const propertyRequired = 'Propriété requise.';
  static const dateInvalid = 'Date invalide, format jj/mm/aaaa.';
  static const datePast = 'La date ne peut pas être passée.';
  static const dateTooFar = 'La date doit être dans les 365 prochains jours.';
  static const repeatMessage = 'Repris de la dernière tâche.';
  static const noTaskToRepeat = 'Aucune tâche à reprendre.';

  PropertyOption? _property;
  UnitOption? _unit;
  List<UnitOption> _units = const [];
  CleaningType _type = CleaningType.departure;
  CleaningPriority _priority = CleaningPriority.normal;
  late String _date = DateInput.format(_today.add(const Duration(days: 1)));
  PlanningMember? _assignee;
  List<String> _items = const [];
  String _notes = '';
  bool _tried = false;
  bool _dateTouched = false;
  String? _expressMessage;
  _Snapshot? _undo;
  int _unitsTicket = 0;
  String? _unitsError;

  PropertyOption? get property => _property;
  UnitOption? get unit => _unit;
  List<UnitOption> get units => _units;
  CleaningType get type => _type;
  CleaningPriority get priority => _priority;
  String get date => _date;
  PlanningMember? get assignee => _assignee;
  List<String> get items => _items;
  String get notes => _notes;
  String? get expressMessage => _expressMessage;
  String? get unitsError => _unitsError;

  DateTime get _today {
    final now = _clock.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  Future<CleaningLookups> fetch() async {
    final (properties, members) = await (
      _lookup.properties(organization),
      _lookup.members(organization),
    ).read;
    return CleaningLookups(
      properties: properties,
      assignees: [
        for (final member in members)
          if (member.isAssignable && member.role != 'accountant') member,
      ],
    );
  }

  DateTime get today => _today;
  DateTime get lastDay => _today.add(const Duration(days: maxDays));

  String? get propertyError =>
      _tried && _property == null ? propertyRequired : null;

  String? get dateError {
    if (!_tried && !_dateTouched) return null;
    final parsed = DateInput.parse(_date);
    if (parsed == null) return dateInvalid;
    final today = _today;
    if (parsed.isBefore(today)) return datePast;
    if (parsed.isAfter(today.add(const Duration(days: maxDays)))) {
      return dateTooFar;
    }
    return null;
  }

  int get missingCount =>
      (_property == null ? 1 : 0) + (_date.trim().isEmpty ? 1 : 0);

  Future<void> selectProperty(PropertyOption? value) async {
    if (value?.id == _property?.id) return;
    _property = value;
    _unit = null;
    _units = const [];
    _unitsError = null;
    final ticket = ++_unitsTicket;
    notifySafely();
    if (value == null) return;
    try {
      final loaded = await _lookup.units(organization, value.id);
      if (ticket != _unitsTicket) return;
      _units = loaded;
    } on Exception catch (error, stack) {
      logger.error('Lots du bien illisibles', error: error, stack: stack);
      if (ticket != _unitsTicket) return;
      _unitsError = 'Lots indisponibles. Réessayez.';
    }
    notifySafely();
  }

  void selectUnit(UnitOption? value) {
    _unit = value;
    notifySafely();
  }

  void setType(CleaningType value) {
    _type = value;
    notifySafely();
  }

  void setPriority(CleaningPriority value) {
    _priority = value;
    notifySafely();
  }

  void setDate(String value) {
    _date = value;
    _dateTouched = true;
    notifySafely();
  }

  void setAssignee(PlanningMember? value) {
    _assignee = value;
    notifySafely();
  }

  void setNotes(String value) => _notes = value;

  void addItem() {
    _items = [..._items, ''];
    notifySafely();
  }

  void setItem(int index, String value) {
    _items = [
      for (var i = 0; i < _items.length; i++) i == index ? value : _items[i],
    ];
  }

  void removeItem(int index) {
    _items = [
      for (var i = 0; i < _items.length; i++)
        if (i != index) _items[i],
    ];
    notifySafely();
  }

  /// « Refaire » : reprend bien, lot, type et responsable de la dernière
  /// tâche ; la date repart de demain.
  Future<String?> repeatLast() async {
    final lookups = state.dataOrNull;
    if (lookups == null) return null;
    final last = await _service.latestTask(organization);
    if (last == null) return noTaskToRepeat;
    _undo = (
      property: _property,
      unit: _unit,
      units: _units,
      type: _type,
      date: _date,
      assignee: _assignee,
    );
    _property = PropertyOption(
      id: last.propertyId,
      name: last.propertyName,
      city: last.propertyCity,
    );
    _unit = last.unitId == null
        ? null
        : UnitOption(
            id: last.unitId!,
            reference: last.unitReference ?? '',
            propertyId: last.propertyId,
            propertyName: last.propertyName,
          );
    _units = const [];
    _type = last.type;
    _date = DateInput.format(_today.add(const Duration(days: 1)));
    _assignee = lookups.assignees
        .where((member) => member.userId == last.assignee?.userId)
        .firstOrNull;
    _expressMessage = repeatMessage;
    final ticket = ++_unitsTicket;
    notifySafely();
    try {
      final loaded = await _lookup.units(organization, last.propertyId);
      if (ticket == _unitsTicket) _units = loaded;
    } on Exception catch (error, stack) {
      logger.error('Lots du bien illisibles', error: error, stack: stack);
      if (ticket == _unitsTicket) {
        _unitsError = 'Lots indisponibles. Réessayez.';
      }
    }
    notifySafely();
    return null;
  }

  void undoExpress() {
    final snapshot = _undo;
    if (snapshot == null) return;
    _property = snapshot.property;
    _unit = snapshot.unit;
    _units = snapshot.units;
    _type = snapshot.type;
    _date = snapshot.date;
    _assignee = snapshot.assignee;
    _expressMessage = null;
    _undo = null;
    _unitsTicket++;
    notifySafely();
  }

  /// Un envoi après une panne réseau reprend la même clé : le serveur ne crée
  /// pas de doublon.
  Future<WriteResult?> submit() async {
    _tried = true;
    notifySafely();
    final property = _property;
    final date = DateInput.parse(_date);
    if (property == null || date == null || dateError != null) return null;
    final draft = CleaningDraft(
      propertyId: property.id,
      unitId: _unit?.id,
      type: _type,
      priority: _priority,
      scheduledOn: date,
      assigneeUserId: _assignee?.userId,
      items: [
        for (final item in _items)
          if (item.trim().isNotEmpty) item.trim(),
      ],
      notes: _notes,
    );
    return write(draft.toJson().toString(), (key) async {
      await _service.create(organization, draft, clientId: key);
    });
  }
}

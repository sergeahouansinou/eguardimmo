import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../planning/models/date_input.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_lease.dart';
import '../services/agency_inspections_service.dart';
import '../services/inspection_lookup_service.dart';

enum ExitConformity(final bool? value, final String label) {
  yes(true, 'Oui'),
  no(false, 'Non'),
  unknown(null, 'À préciser'),
}

typedef _Snapshot = ({
  InspectionKind kind,
  InspectionLease? lease,
  String date,
  InspectionPerformer performer,
});

/// Création d'un brouillon d'état des lieux (planche 106). Le `client_id` est
/// la clé d'idempotence : un renvoi après une coupure ne crée pas de doublon.
class InspectionFormViewModel(
  final AgencyInspectionsService _service,
  final InspectionLookupService _lookup,
  final AppClock _clock,
  final String organization, {
  final InspectionKind initialKind = InspectionKind.entry,
  final String? initialLeaseId,
  super.logger,
}) extends AsyncViewModel<List<InspectionLease>>
    with IdempotentWrites<List<InspectionLease>> {
  static const leaseRequired = 'Choisissez le bail de ce logement.';
  static const dateInvalid = 'Date invalide, format jj/mm/aaaa.';
  static const dateFuture = 'La date ne peut pas être dans le futur.';
  static const noLeaseToday = 'Aucun bail ne débute aujourd’hui.';
  static const noEntryToCopy = 'Aucun état d’entrée à reprendre.';
  static const todayMessage = 'Bail, date et intervenant repris de l’agenda.';
  static const fromEntryMessage = 'Sortie préparée depuis l’état d’entrée.';

  late InspectionKind _kind = initialKind;
  InspectionLease? _lease;
  late String _date = DateInput.format(_today);
  InspectionPerformer _performer = InspectionPerformer.agent;
  ExitConformity _exitMatches = ExitConformity.unknown;
  String _notes = '';
  bool _tried = false;
  bool _dateTouched = false;
  String? _expressMessage;
  _Snapshot? _undo;
  Inspection? _created;

  InspectionKind get kind => _kind;
  InspectionLease? get lease => _lease;
  String get date => _date;
  InspectionPerformer get performer => _performer;
  ExitConformity get exitMatches => _exitMatches;
  String? get expressMessage => _expressMessage;
  Inspection? get created => _created;

  DateTime get today => _today;

  DateTime get _today {
    final now = _clock.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  Future<List<InspectionLease>> fetch() async {
    final leases = await _lookup.leases(organization);
    final wanted = initialLeaseId;
    if (_lease == null && wanted != null) {
      _lease = leases.where((lease) => lease.id == wanted).firstOrNull;
    }
    return leases;
  }

  String? get leaseError => _tried && _lease == null ? leaseRequired : null;

  String? get dateError {
    if (!_tried && !_dateTouched && _date.isEmpty) return null;
    final parsed = DateInput.parse(_date);
    if (parsed == null) return dateInvalid;
    if (parsed.isAfter(_today)) return dateFuture;
    return null;
  }

  int get missingCount =>
      (_lease == null ? 1 : 0) + (_date.trim().isEmpty ? 1 : 0);

  void setKind(InspectionKind value) {
    _kind = value;
    if (value == InspectionKind.entry) _exitMatches = ExitConformity.unknown;
    notifySafely();
  }

  void selectLease(InspectionLease value) {
    _lease = value;
    notifySafely();
  }

  void setDate(String value) {
    _date = value;
    _dateTouched = true;
    notifySafely();
  }

  void setPerformer(InspectionPerformer value) {
    _performer = value;
    notifySafely();
  }

  void setExitMatches(ExitConformity value) {
    _exitMatches = value;
    notifySafely();
  }

  void setNotes(String value) => _notes = value;

  /// « Entrée du jour » : le bail qui débute aujourd'hui, réalisé par l'agence.
  String? todayEntry() {
    final leases = state.dataOrNull ?? const [];
    final match = leases
        .where((lease) => !lease.isDraft && _sameDay(lease.startsOn, _today))
        .firstOrNull;
    if (match == null) return noLeaseToday;
    _remember();
    _kind = InspectionKind.entry;
    _lease = match;
    _date = DateInput.format(_today);
    _performer = InspectionPerformer.agent;
    _exitMatches = ExitConformity.unknown;
    _expressMessage = todayMessage;
    notifySafely();
    return null;
  }

  /// « Depuis l'entrée » : sortie du bail dont l'entrée la plus récente n'a
  /// pas encore de sortie, avec le même intervenant.
  Future<String?> exitFromEntry() async {
    final leases = state.dataOrNull ?? const [];
    final rows = await _service.rows(organization);
    final exits = {
      for (final row in rows)
        if (row.kind == InspectionKind.exit) row.leaseId,
    };
    final entry = rows
        .where(
          (row) =>
              row.kind == InspectionKind.entry && !exits.contains(row.leaseId),
        )
        .firstOrNull;
    final match = entry == null
        ? null
        : leases.where((lease) => lease.id == entry.leaseId).firstOrNull;
    if (entry == null || match == null) return noEntryToCopy;
    _remember();
    _kind = InspectionKind.exit;
    _lease = match;
    _date = DateInput.format(_today);
    _performer = entry.performer;
    _expressMessage = fromEntryMessage;
    notifySafely();
    return null;
  }

  void undoExpress() {
    final snapshot = _undo;
    if (snapshot == null) return;
    _kind = snapshot.kind;
    _lease = snapshot.lease;
    _date = snapshot.date;
    _performer = snapshot.performer;
    _expressMessage = null;
    _undo = null;
    notifySafely();
  }

  void _remember() {
    _undo = (kind: _kind, lease: _lease, date: _date, performer: _performer);
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<WriteResult?> submit() async {
    _tried = true;
    notifySafely();
    final lease = _lease;
    final date = DateInput.parse(_date);
    if (lease == null || date == null || dateError != null) return null;
    final draft = InspectionDraft(
      leaseId: lease.id,
      kind: _kind,
      performedOn: date,
      performer: _performer,
      exitMatchesEntry: _kind == InspectionKind.exit
          ? _exitMatches.value
          : null,
      notes: _notes,
    );
    return write(
      '${draft.leaseId}|${draft.kind.key}|$_date|${draft.performer.key}|${draft.exitMatchesEntry}|${draft.notes}',
      (key) async {
        _created = await _service.createDraft(
          organization,
          draft,
          clientId: key,
        );
      },
    );
  }
}

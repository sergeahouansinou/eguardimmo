import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../models/portfolio.dart';
import '../models/attestation.dart';
import '../services/attestations_service.dart';

/// Écran des attestations : un bail, un type, une période (loyer) ou une date
/// (domicile). La liste est celle des attestations déjà émises pour le bail
/// choisi, ou de toute l'agence tant qu'aucun bail n'est choisi.
class AttestationsViewModel(
  final AttestationsService _service,
  final String organization,
  final DateTime Function() _now, {
  final String? initialLeaseId,
  AttestationType initialType = AttestationType.rent,
  super.logger,
}) extends AsyncViewModel<List<Attestation>>
    with IdempotentWrites<List<Attestation>> {
  AgencyLease? _lease;
  String? _pendingLeaseId = initialLeaseId;
  AttestationType _type = initialType;
  DateTime? _start;
  DateTime? _end;
  DateTime? _asOf;
  Attestation? _issued;

  AgencyLease? get lease => _lease;
  AttestationType get type => _type;
  DateTime? get start => _start;
  DateTime? get end => _end;
  DateTime? get asOf => _asOf;
  Attestation? get issued => _issued;

  @override
  Future<List<Attestation>> fetch() async {
    final pending = _pendingLeaseId;
    if (pending != null) {
      _lease = await _service.lease(organization, pending);
      _pendingLeaseId = null;
      _applyLeaseDefaults();
    }
    return _service.attestations(organization, leaseId: _lease?.id);
  }

  Future<void> selectLease(AgencyLease? lease) {
    _lease = lease;
    _issued = null;
    _applyLeaseDefaults();
    return load(keepPrevious: false);
  }

  void selectType(AttestationType type) {
    _type = type;
    _issued = null;
    notifySafely();
  }

  void setPeriod(DateTime? start, DateTime? end) {
    _start = start;
    _end = end;
    notifySafely();
  }

  void setAsOf(DateTime? day) {
    _asOf = day;
    notifySafely();
  }

  void useLastMonth() {
    final today = _today();
    _start = DateTime(today.year, today.month - 1);
    _end = DateTime(today.year, today.month, 0);
    notifySafely();
  }

  DateTime _today() {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  void _applyLeaseDefaults() {
    final lease = _lease;
    final today = _today();
    if (lease == null) return;
    if (_start == null && _end == null) {
      _start = DateTime(today.year, today.month - 1);
      _end = DateTime(today.year, today.month, 0);
    }
    if (_start != null && _start!.isBefore(lease.startsOn)) {
      _start = lease.startsOn;
    }
  }

  String? get formError {
    final lease = _lease;
    if (lease == null) return 'Choisissez un bail.';
    final today = _today();
    switch (_type) {
      case AttestationType.rent:
        final start = _start;
        final end = _end;
        if (start == null || end == null) {
          return 'Indiquez le début et la fin de la période.';
        }
        if (end.isBefore(start)) {
          return 'La fin de la période doit suivre son début.';
        }
        if (start.isBefore(lease.startsOn)) {
          return 'La période ne peut pas commencer avant le début du bail (${Formatters.dateLong(lease.startsOn)}).';
        }
        if (end.isAfter(today)) {
          return 'La période ne peut pas se terminer dans le futur.';
        }
        if (!end.isBefore(DateTime(start.year, start.month + 24, start.day))) {
          return 'La période ne peut pas dépasser 24 mois.';
        }
      case AttestationType.residence:
        if (_asOf case final day? when day.isAfter(today)) {
          return 'La date ne peut pas être dans le futur.';
        }
    }
    return null;
  }

  bool get canSubmit => formError == null && !busy;

  AttestationCommand? get command {
    final lease = _lease;
    if (lease == null) return null;
    return AttestationCommand(
      leaseId: lease.id,
      type: _type,
      periodStart: _start,
      periodEnd: _end,
      asOf: _asOf,
    );
  }

  Future<WriteResult> issue() async {
    final request = command;
    if (request == null || !canSubmit) return const WriteIgnored();
    final result = await write(request.fingerprint, (key) async {
      _issued = await _service.issue(
        organization,
        request,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }
}

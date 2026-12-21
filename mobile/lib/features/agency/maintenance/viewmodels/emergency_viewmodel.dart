import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../models/agency_intervention.dart';
import '../../models/intervention_detail.dart';
import '../../services/agency_maintenance_service.dart';
import '../models/emergency_draft.dart';

/// Engagement d'urgence : quatre écritures enchaînées (création, qualification,
/// assignation, engagement). Chaque reprise relit l'intervention et ne rejoue
/// que ce qui reste à faire : une panne en cours de route ne crée jamais de
/// doublon et ne laisse pas l'intervention dans un état inconnu de l'écran.
class EmergencyViewModel(
  final AgencyMaintenanceService _service,
  final String organization, {
  final AppLogger logger = const AppLogger(),
}) extends ChangeNotifier {
  final Map<EmergencyStep, StepStatus> _status = {
    for (final step in EmergencyStep.values) step: StepStatus.waiting,
  };
  final Map<EmergencyStep, String> _keys = {};
  String? _interventionId;
  String? _failure;
  InterventionDetail? _result;
  bool _running = false;
  bool _disposed = false;

  String? get interventionId => _interventionId;

  String? get failure => _failure;

  InterventionDetail? get result => _result;

  bool get running => _running;

  bool get started => _status.values.any((s) => s != StepStatus.waiting);

  bool get completed => _status[EmergencyStep.engage] == StepStatus.done;

  StepStatus statusOf(EmergencyStep step) => _status[step]!;

  Future<void> run(EmergencyDraft draft) async {
    if (_running || completed) return;
    _running = true;
    _failure = null;
    notifySafely();
    try {
      for (final step in EmergencyStep.values) {
        if (_status[step] == StepStatus.done) continue;
        if (step == EmergencyStep.assign && draft.supplier == null) {
          _status[step] = StepStatus.done;
          continue;
        }
        _status[step] = StepStatus.running;
        notifySafely();
        await _execute(step, draft);
        _status[step] = StepStatus.done;
        _keys.remove(step);
      }
      await _loadResult();
    } on ApiException catch (error) {
      _fail(ApiErrorText.of(error));
    } on Exception catch (error, stack) {
      logger.error(
        'Engagement d’urgence impossible',
        error: error,
        stack: stack,
      );
      _fail(AsyncViewModel.genericFailure);
    } finally {
      _running = false;
      notifySafely();
    }
  }

  Future<void> _loadResult() async {
    try {
      _result = await _current();
    } on Exception catch (error, stack) {
      logger.error('Relecture impossible', error: error, stack: stack);
    }
  }

  void _fail(String message) {
    _failure = message;
    for (final step in EmergencyStep.values) {
      if (_status[step] == StepStatus.running) {
        _status[step] = StepStatus.failed;
      }
    }
  }

  Future<void> _execute(EmergencyStep step, EmergencyDraft draft) async {
    final key = _keys.putIfAbsent(step, IdempotencyKey.generate);
    switch (step) {
      case EmergencyStep.create:
        final detail = await _service.create(
          organization,
          draft.intervention,
          idempotencyKey: key,
        );
        _interventionId = detail.id;
      case EmergencyStep.qualify:
        final detail = await _current();
        if (detail.status != InterventionStatus.reported) return;
        await _service.qualify(
          organization,
          detail.id,
          draft.qualification,
          lockVersion: detail.lockVersion,
          estimatedAmount: null,
          idempotencyKey: key,
        );
      case EmergencyStep.assign:
        final detail = await _current();
        final supplier = draft.supplier!;
        if (detail.supplierPartyId == supplier.partyId) return;
        await _service.assign(
          organization,
          detail.id,
          supplier.partyId,
          lockVersion: detail.lockVersion,
          idempotencyKey: key,
        );
      case EmergencyStep.engage:
        final detail = await _current();
        if (detail.status == InterventionStatus.approved) return;
        await _service.engage(
          organization,
          detail.id,
          draft.engagement,
          lockVersion: detail.lockVersion,
          idempotencyKey: key,
        );
    }
  }

  Future<InterventionDetail> _current() =>
      _service.intervention(organization, _interventionId!);

  @protected
  void notifySafely() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

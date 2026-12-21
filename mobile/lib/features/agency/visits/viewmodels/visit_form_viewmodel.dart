import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/utils/api_error_text.dart';
import '../listings/services/leads_service.dart';
import '../models/visit_draft.dart';
import '../models/visit_event.dart';
import '../models/visit_form_args.dart';
import '../services/visits_service.dart';
import 'guarded_writes.dart';

class const VisitSaved({
  required final String eventId,
  final String? leadFailure,
}) {}

class VisitFormViewModel(
  final VisitsService _service,
  final LeadsService _leads,
  final String organization, {
  final VisitEvent? event,
  final VisitPrefill? prefill,
  @override final AppLogger logger = const AppLogger(),
}) extends ChangeNotifier with GuardedWrites {
  static const _duplicateHint =
      'La visite a peut-être été créée : vérifiez l’agenda avant de réessayer.';

  bool get isEdit => event != null;

  @override
  String explain(ApiException error) => PlanningErrors.text(error);

  Future<SaveResult<VisitSaved>> save(VisitDraft draft) => guarded(() async {
    if (event case final current?) {
      await _service.update(
        organization,
        current.id,
        draft,
        lockVersion: current.lockVersion,
      );
      return VisitSaved(eventId: current.id);
    }
    final created = await _service.create(organization, draft);
    return VisitSaved(
      eventId: created.id,
      leadFailure: await _answerLead(created.id),
    );
  }, uncertainHint: isEdit ? null : _duplicateHint);

  Future<String?> _answerLead(String eventId) async {
    final lead = prefill?.leadId;
    if (lead == null || isEdit) return null;
    try {
      await _leads.answer(organization, lead, eventId: eventId);
      return null;
    } on ApiException catch (error) {
      return ApiErrorText.of(error);
    }
  }
}

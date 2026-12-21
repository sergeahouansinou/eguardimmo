import 'visit_event.dart';

class const VisitPrefill({
  required final String leadId,
  final String? prospectName,
  final String? notes,
}) {}

class const VisitFormArgs({
  final VisitDetail? detail,
  final VisitPrefill? prefill,
}) {
  VisitEvent? get event => detail?.event;

  @override
  bool operator ==(Object other) =>
      other is VisitFormArgs &&
      other.event?.id == event?.id &&
      other.prefill?.leadId == prefill?.leadId;

  @override
  int get hashCode => Object.hash(event?.id, prefill?.leadId);
}

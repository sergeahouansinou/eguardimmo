import '../../models/agency_intervention.dart';
import '../../shared/planche/planche.dart';

String journalStatusLabel(InterventionStatus status) => switch (status) {
  InterventionStatus.awaitingApproval => 'Accord attendu',
  _ => status.label,
};

PlancheTone journalStatusTone(InterventionStatus status) => switch (status) {
  InterventionStatus.quoting ||
  InterventionStatus.awaitingApproval => PlancheTone.warning,
  InterventionStatus.completed || InterventionStatus.invoiced => PlancheTone.ok,
  InterventionStatus.declined ||
  InterventionStatus.cancelled ||
  InterventionStatus.closed => PlancheTone.neutral,
  _ => PlancheTone.info,
};

PlancheBadge journalStatusBadge(InterventionStatus status) => PlancheBadge(
  label: journalStatusLabel(status),
  tone: journalStatusTone(status),
);

PlancheBadge journalPriorityBadge(InterventionPriority priority) =>
    PlancheBadge(
      label: priority.label,
      tone: switch (priority) {
        InterventionPriority.urgent => PlancheTone.danger,
        InterventionPriority.normal => PlancheTone.ok,
        InterventionPriority.low => PlancheTone.neutral,
      },
    );

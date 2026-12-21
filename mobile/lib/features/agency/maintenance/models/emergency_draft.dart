import '../../models/agency_intervention.dart';
import '../../models/intervention_commands.dart';
import '../../models/intervention_detail.dart';

enum EmergencyStep(final String label) {
  create('Création de l’intervention'),
  qualify('Qualification en urgence'),
  assign('Assignation du prestataire'),
  engage('Engagement des travaux'),
}

enum StepStatus() {
  waiting,
  running,
  done,
  failed,
}

class const EmergencySupplier({
  required final String partyId,
  required final String name,
}) {}

class const EmergencyDraft({
  required final String natureTermId,
  required final String title,
  required final String description,
  required final String reason,
  final String? unitId,
  final String? leaseId,
  final String? mandateId,
  final bool commonArea = false,
  final String room = '',
  final int? estimatedAmount,
  final EmergencySupplier? supplier,
}) {
  NewIntervention get intervention => NewIntervention(
    natureTermId: natureTermId,
    title: title,
    description: description,
    unitId: commonArea ? null : unitId,
    leaseId: commonArea ? leaseId : null,
    mandateId: commonArea && leaseId == null ? mandateId : null,
    commonArea: commonArea,
    room: room,
    priority: InterventionPriority.urgent,
    reportedUrgency: ReportedUrgency.urgent,
  );

  QualifyCommand get qualification => QualifyCommand(
    priority: InterventionPriority.urgent,
    responsibility: Responsibility.undetermined,
    estimatedAmount: estimatedAmount,
  );

  EngageCommand get engagement =>
      EngageCommand(basis: EngageBasis.emergency, reason: reason);
}

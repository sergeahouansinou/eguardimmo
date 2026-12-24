import '../../../core/utils/formatters.dart';
import 'agency_intervention.dart';
import 'intervention_detail.dart';

enum DeclineReason(final String label, final String key) {
  duplicate('Doublon', 'duplicate'),
  outOfScope('Hors périmètre', 'out_of_scope'),
  notAnIssue('Pas un problème', 'not_an_issue'),
  tenantResponsibility('À la charge du locataire', 'tenant_responsibility'),
  other('Autre motif', 'other'),
}

enum ApprovalDecision(final String label, final String key) {
  accept('Accord du propriétaire', 'accept'),
  refuse('Refus du propriétaire', 'refuse'),
}

class const QualifyCommand({
  required final InterventionPriority priority,
  required final Responsibility responsibility,
  final DateTime? dueOn,
  final int? estimatedAmount,
}) {}

enum EngageBasis(final String label, final String key) {
  underCeiling('Sous le plafond du mandat', 'under_ceiling'),
  emergency('Urgence', 'emergency'),
}

class const EngageCommand({
  required final EngageBasis basis,
  final String reason = '',
}) {}

class const CompleteCommand({
  required final DateTime completedOn,
  required final String note,
}) {}

class const CloseCommand({final String noInvoiceReason = ''}) {}

enum ReportedUrgency(final String label, final String key) {
  urgent('Urgente', 'urgent'),
  soon('Rapidement', 'soon'),
  normal('Normale', 'normal'),
}

class const NewIntervention({
  required final String natureTermId,
  required final String title,
  required final String description,
  final String? unitId,
  final String? leaseId,
  final String? mandateId,
  final bool commonArea = false,
  final String room = '',
  final String availability = '',
  final InterventionPriority priority = InterventionPriority.normal,
  final ReportedUrgency? reportedUrgency,
  final String? equipmentId,
  final DateTime? dueOn,
}) {
  Map<String, Object?> toJson() => {
    'nature_term_id': natureTermId,
    'title': title,
    'description': description,
    'unit_id': ?unitId,
    'lease_id': ?leaseId,
    'mandate_id': ?mandateId,
    if (commonArea) 'common_area': true,
    if (room.isNotEmpty) 'room': room,
    if (availability.isNotEmpty) 'availability': availability,
    'priority': priority.name,
    'reported_urgency': ?reportedUrgency?.key,
    'equipment_id': ?equipmentId,
    if (dueOn case final day?) 'due_on': Formatters.isoDate(day),
  };

  String get fingerprint =>
      '$natureTermId|$title|$description|$unitId|$leaseId|$mandateId|$commonArea|$room|$availability|${priority.name}|${reportedUrgency?.key}|$equipmentId|${dueOn == null ? '' : Formatters.isoDate(dueOn!)}';
}

class const DeclineCommand({
  required final DeclineReason reason,
  required final String note,
}) {}

class const DecisionCommand({
  required final String approvalId,
  required final ApprovalDecision decision,
  required final String proofFileId,
  final String comment = '',
}) {}

class const CommentCommand({
  required final String text,
  final bool visibleToTenant = false,
  final bool visibleToOwner = false,
}) {}

enum ReminderKind(final String label, final String key) {
  reminder('Relance', 'reminder'),
  call('Appel', 'call'),
  email('E-mail', 'email'),
  visit('Visite', 'visit'),
  note('Note', 'note'),
}

class const ReminderCommand({
  required final ReminderKind kind,
  required final DateTime performedOn,
  final String note = '',
}) {
  String get day => Formatters.isoDate(performedOn);
}

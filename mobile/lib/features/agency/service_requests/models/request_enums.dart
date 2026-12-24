import '../../models/agency_intervention.dart';
import '../../models/intervention_commands.dart';
import '../../models/intervention_detail.dart';
import '../../shared/planche/planche.dart';

enum RequestFilter(
  final String label,
  final String menuLabel,
  final Set<InterventionStatus> statuses,
) {
  all('Tout', 'Tout', {}),
  reported('Signalées', 'Signalées', {InterventionStatus.reported}),
  qualified('Qualifiées', 'Qualifiées', {InterventionStatus.qualified}),
  inProgress('En cours', 'En cours', {
    InterventionStatus.quoting,
    InterventionStatus.awaitingApproval,
    InterventionStatus.approved,
    InterventionStatus.scheduled,
    InterventionStatus.inProgress,
  }),
  completed('Terminées', 'Terminées', {
    InterventionStatus.completed,
    InterventionStatus.invoiced,
  }),
  closed('Clôturées', 'Clôturées', {InterventionStatus.closed}),
  declined('Sans suite', 'Sans suite', {
    InterventionStatus.declined,
    InterventionStatus.cancelled,
  });

  bool accepts(InterventionStatus status) =>
      statuses.isEmpty || statuses.contains(status);
}

extension RequestStatusView on InterventionStatus {
  String get requestLabel => switch (this) {
    InterventionStatus.reported => 'Signalée',
    InterventionStatus.qualified => 'Qualifiée',
    InterventionStatus.quoting => 'Devis en cours',
    InterventionStatus.awaitingApproval => 'Accord attendu',
    InterventionStatus.approved => 'Approuvée',
    InterventionStatus.scheduled => 'Planifiée',
    InterventionStatus.inProgress => 'En cours',
    InterventionStatus.completed => 'Terminée',
    InterventionStatus.invoiced => 'Facturée',
    InterventionStatus.closed => 'Clôturée',
    InterventionStatus.declined => 'Sans suite',
    InterventionStatus.cancelled => 'Annulée',
  };

  PlancheTone get requestTone => switch (this) {
    InterventionStatus.reported ||
    InterventionStatus.qualified ||
    InterventionStatus.approved ||
    InterventionStatus.scheduled ||
    InterventionStatus.inProgress => PlancheTone.info,
    InterventionStatus.quoting ||
    InterventionStatus.awaitingApproval => PlancheTone.warning,
    InterventionStatus.completed ||
    InterventionStatus.invoiced => PlancheTone.ok,
    InterventionStatus.closed ||
    InterventionStatus.declined ||
    InterventionStatus.cancelled => PlancheTone.neutral,
  };

  bool get isOpenRequest => switch (this) {
    InterventionStatus.completed ||
    InterventionStatus.invoiced ||
    InterventionStatus.closed ||
    InterventionStatus.declined ||
    InterventionStatus.cancelled => false,
    _ => true,
  };

  bool get isResolved =>
      this == InterventionStatus.completed ||
      this == InterventionStatus.invoiced ||
      this == InterventionStatus.closed;
}

extension RequestPriorityView on InterventionPriority {
  PlancheTone get requestTone => switch (this) {
    InterventionPriority.urgent => PlancheTone.danger,
    InterventionPriority.normal => PlancheTone.ok,
    InterventionPriority.low => PlancheTone.neutral,
  };
}

extension RequestUrgencyView on ReportedUrgency {
  static ReportedUrgency? parse(String? key) {
    for (final urgency in ReportedUrgency.values) {
      if (urgency.key == key) return urgency;
    }
    return null;
  }
}

extension RequestDeclineView on DeclineReason {
  String get requestLabel => switch (this) {
    DeclineReason.duplicate => 'Doublon',
    DeclineReason.outOfScope => 'Hors périmètre',
    DeclineReason.notAnIssue => 'Pas de désordre constaté',
    DeclineReason.tenantResponsibility => 'Entretien locatif',
    DeclineReason.other => 'Autre motif',
  };
}

extension RequestResponsibilityView on Responsibility {
  static const display = [
    Responsibility.owner,
    Responsibility.tenant,
    Responsibility.shared,
    Responsibility.undetermined,
  ];
}

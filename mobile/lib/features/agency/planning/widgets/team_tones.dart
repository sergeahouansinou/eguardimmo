import '../../shared/planche/planche.dart';
import '../models/team_enums.dart';

extension ServiceTypeTone on ServiceType {
  PlancheTone get tone => switch (this) {
    ServiceType.morning || ServiceType.evening => PlancheTone.warning,
    ServiceType.afternoon || ServiceType.night => PlancheTone.info,
    ServiceType.fullDay => PlancheTone.ok,
    ServiceType.custom => PlancheTone.neutral,
  };
}

extension ServiceStatusTone on ServiceStatus {
  PlancheTone get tone => switch (this) {
    ServiceStatus.draft => PlancheTone.warning,
    ServiceStatus.published => PlancheTone.ok,
    ServiceStatus.archived => PlancheTone.neutral,
  };
}

extension UnavailabilityTypeTone on UnavailabilityType {
  PlancheTone get tone => switch (this) {
    UnavailabilityType.leave => PlancheTone.info,
    UnavailabilityType.sick => PlancheTone.danger,
    UnavailabilityType.personal => PlancheTone.neutral,
    UnavailabilityType.training => PlancheTone.warning,
    UnavailabilityType.other => PlancheTone.neutral,
  };
}

PlancheTone approvalTone({required bool approved}) =>
    approved ? PlancheTone.ok : PlancheTone.warning;

String approvalLabel({required bool approved}) =>
    approved ? 'Approuvée' : 'En attente';

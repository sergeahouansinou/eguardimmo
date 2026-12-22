import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../models/tenant_intervention.dart';

extension RequestStatePresentation on RequestState {
  String get shortLabel => switch (this) {
    RequestState.reported => 'À l’étude',
    RequestState.inProgress => 'En cours',
    RequestState.done => 'Terminée',
    RequestState.declined => 'Classée sans suite',
    RequestState.cancelled => 'Annulée',
  };

  StatusTone get tone => switch (this) {
    RequestState.reported => StatusTone.info,
    RequestState.inProgress => StatusTone.warn,
    RequestState.done => StatusTone.ok,
    RequestState.declined || RequestState.cancelled => StatusTone.neutral,
  };
}

extension UrgencyPresentation on Urgency {
  String get shortLabel => switch (this) {
    Urgency.urgent => 'Urgent',
    Urgency.soon => 'À traiter vite',
    Urgency.normal => 'Peut attendre',
  };

  StatusTone get tone => switch (this) {
    Urgency.urgent => StatusTone.error,
    Urgency.soon => StatusTone.warn,
    Urgency.normal => StatusTone.neutral,
  };
}

/// « Signalé il y a 4 jours » pendant la première semaine, sinon la date.
String reportedAgo(DateTime reportedOn, DateTime now) {
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(reportedOn.year, reportedOn.month, reportedOn.day))
      .inDays;
  return switch (days) {
    <= 0 => 'Signalé aujourd’hui',
    1 => 'Signalé hier',
    < 7 => 'Signalé il y a $days jours',
    _ => 'Signalé le ${SpDates.full(reportedOn)}',
  };
}

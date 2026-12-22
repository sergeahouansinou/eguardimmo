import '../../../../core/utils/json_reader.dart';
import '../../equipment/models/equipment.dart';
import '../../maintenance_plans/models/maintenance_plan.dart';
import '../../models/agency_intervention.dart';

class const MaintenanceOverview({
  required final int equipmentTotal,
  required final int operational,
  required final int needsMaintenance,
  required final int plansOverdue,
  required final int interventionsThisMonth,
  final double? averageDays,
}) {
  factory MaintenanceOverview.fromJson(Map<String, Object?> json) {
    final equipment = Json.child(json, 'equipment');
    final plans = Json.child(json, 'plans');
    final interventions = Json.child(json, 'interventions');
    final average = interventions['average_days'];
    if (average != null && average is! num) {
      throw const FormatException('« average_days » : nombre ou null attendu');
    }
    return MaintenanceOverview(
      equipmentTotal: Json.integer(equipment, 'total'),
      operational: Json.integer(equipment, 'operational'),
      needsMaintenance: Json.integer(equipment, 'needs_maintenance'),
      plansOverdue: Json.integer(plans, 'overdue'),
      interventionsThisMonth: Json.integer(interventions, 'this_month'),
      averageDays: (average as num?)?.toDouble(),
    );
  }
}

class const MaintenanceBoard({
  required final MaintenanceOverview overview,
  required final List<AgencyIntervention> interventions,
  required final List<Equipment> equipment,
  required final List<MaintenancePlan> plans,
  required final Map<String, String> natures,
}) {}

enum BoardTab(final String label) {
  journal('Journal'),
  equipment('Équipements'),
  plans('Plans'),
}

const _openStatuses = {
  InterventionStatus.reported,
  InterventionStatus.qualified,
  InterventionStatus.quoting,
  InterventionStatus.awaitingApproval,
  InterventionStatus.approved,
  InterventionStatus.scheduled,
  InterventionStatus.inProgress,
};

enum JournalFilter(final String label, final Set<InterventionStatus> statuses) {
  all('Toutes', {}),
  overdue('En retard', {}),
  reported('Signalées', {InterventionStatus.reported}),
  qualified('Qualifiées', {InterventionStatus.qualified}),
  quotes('Devis', {
    InterventionStatus.quoting,
    InterventionStatus.awaitingApproval,
  }),
  scheduled('Planifiées', {InterventionStatus.scheduled}),
  inProgress('En cours', {InterventionStatus.inProgress}),
  completed('Terminées', {
    InterventionStatus.completed,
    InterventionStatus.invoiced,
  }),
  closed('Clôturées', {InterventionStatus.closed});

  bool accepts(AgencyIntervention intervention, DateTime now) {
    if (this == all) return true;
    if (this == overdue) {
      final due = intervention.dueOn;
      final today = DateTime(now.year, now.month, now.day);
      return due != null &&
          due.isBefore(today) &&
          _openStatuses.contains(intervention.status);
    }
    return statuses.contains(intervention.status);
  }
}

bool isOverdue(AgencyIntervention intervention, DateTime now) =>
    JournalFilter.overdue.accepts(intervention, now);

enum EquipmentFilter(final String label, final EquipmentStatus? status) {
  all('Tous', null),
  operational('Opérationnel', EquipmentStatus.operational),
  needsMaintenance('À maintenir', EquipmentStatus.needsMaintenance),
  underRepair('En réparation', EquipmentStatus.underRepair),
  outOfService('Hors service', EquipmentStatus.outOfService),
}

enum PlanFilter(final String label, final bool? active) {
  all('Tous', null),
  enabled('Actifs', true),
  disabled('Inactifs', false),
}

import '../../../../core/utils/json_reader.dart';
import '../../equipment/models/equipment.dart';
import '../../models/agency_intervention.dart';

enum PlanFrequency(final String key, final String label) {
  daily('daily', 'Quotidien'),
  weekly('weekly', 'Hebdomadaire'),
  biweekly('biweekly', 'Bihebdomadaire'),
  monthly('monthly', 'Mensuel'),
  quarterly('quarterly', 'Trimestriel'),
  semiannual('semiannual', 'Semestriel'),
  annual('annual', 'Annuel');

  static PlanFrequency parse(String value) => values.firstWhere(
    (frequency) => frequency.key == value,
    orElse: () => throw FormatException('Fréquence de plan inconnue : $value'),
  );
}

class const PlanEquipment({
  required final String id,
  required final String reference,
  required final String name,
  required final EquipmentCategory category,
  final String? brand,
}) {
  factory PlanEquipment.fromJson(Map<String, Object?> json) => PlanEquipment(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    name: Json.string(json, 'name'),
    brand: Json.stringOrNull(json, 'brand'),
    category: EquipmentCategory.parse(Json.string(json, 'category')),
  );

  String get caption => [?brand, category.label].join(' · ');
}

class const PlanChecklistItem({
  required final String id,
  required final String label,
  required final bool done,
}) {
  factory PlanChecklistItem.fromJson(Map<String, Object?> json) =>
      PlanChecklistItem(
        id: Json.string(json, 'id'),
        label: Json.string(json, 'label'),
        done: Json.boolean(json, 'done'),
      );
}

class const MaintenancePlan({
  required final String id,
  required final String reference,
  required final String title,
  required final PlanFrequency frequency,
  required final InterventionPriority priority,
  required final bool isActive,
  required final bool isOverdue,
  required final PlanEquipment equipment,
  required final int lockVersion,
  final String? description,
  final int? estimatedMinutes,
  final DateTime? nextDueOn,
  final DateTime? lastRunOn,
  final String? notes,
  final String? assigneeName,
  final List<PlanChecklistItem> checklist = const [],
}) {
  factory MaintenancePlan.fromJson(Map<String, Object?> json) {
    final assignee = Json.childOrNull(json, 'assignee');
    return MaintenancePlan(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      title: Json.string(json, 'title'),
      description: Json.stringOrNull(json, 'description'),
      frequency: PlanFrequency.parse(Json.string(json, 'frequency')),
      priority: InterventionPriority.parse(Json.string(json, 'priority')),
      estimatedMinutes: Json.integerOrNull(json, 'estimated_minutes'),
      isActive: Json.boolean(json, 'is_active'),
      isOverdue: Json.boolean(json, 'is_overdue'),
      nextDueOn: json['next_due_on'] == null
          ? null
          : Json.day(json, 'next_due_on'),
      lastRunOn: json['last_run_on'] == null
          ? null
          : Json.day(json, 'last_run_on'),
      notes: Json.stringOrNull(json, 'notes'),
      equipment: PlanEquipment.fromJson(Json.child(json, 'equipment')),
      assigneeName: assignee == null
          ? null
          : Json.stringOrNull(assignee, 'name'),
      checklist: [
        for (final entry in Json.list(json['checklist'], 'checklist'))
          PlanChecklistItem.fromJson(Json.object(entry, 'checklist')),
      ],
      lockVersion: Json.integer(json, 'lock_version'),
    );
  }

  int get doneCount => checklist.where((item) => item.done).length;
}

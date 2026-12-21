import '../../../../core/utils/json_reader.dart';
import 'planning_enums.dart';
import 'planning_parts.dart';

class const PlanningTask({
  required final String id,
  required final String title,
  required final DateTime dueOn,
  required final TaskStatus status,
  required final bool isOverdue,
  required final TaskPriority priority,
  required final List<NamedRef> tenants,
  required final String createdByUserId,
  required final int lockVersion,
  final String? assigneeUserId,
  final bool? assigneeActive,
  final String? assigneeName,
  final DateTime? doneAt,
  final String? doneByUserId,
  final int? remindDaysBefore,
  final String? propertyId,
  final String? propertyName,
  final String? unitId,
  final String? unitReference,
  final String? leaseId,
}) {
  factory PlanningTask.fromJson(Map<String, Object?> json) {
    final assignee = Json.childOrNull(json, 'assignee');
    final property = Json.childOrNull(json, 'property');
    final unit = Json.childOrNull(json, 'unit');
    return PlanningTask(
      id: Json.string(json, 'id'),
      title: Json.string(json, 'title'),
      dueOn: Json.day(json, 'due_on'),
      status: TaskStatus.parse(Json.string(json, 'status')),
      isOverdue: Json.boolean(json, 'is_overdue'),
      assigneeUserId: Json.stringOrNull(json, 'assignee_user_id'),
      assigneeActive: json['assignee_active'] == null
          ? null
          : Json.boolean(json, 'assignee_active'),
      assigneeName: assignee == null
          ? null
          : Json.stringOrNull(assignee, 'name'),
      priority: TaskPriority.parse(Json.string(json, 'priority')),
      doneAt: Json.dateOrNull(json, 'done_at'),
      doneByUserId: Json.stringOrNull(json, 'done_by_user_id'),
      remindDaysBefore: Json.integerOrNull(json, 'remind_days_before'),
      propertyId: Json.stringOrNull(json, 'property_id'),
      propertyName: property == null ? null : Json.string(property, 'name'),
      unitId: Json.stringOrNull(json, 'unit_id'),
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
      leaseId: Json.stringOrNull(json, 'lease_id'),
      tenants: NamedRef.list(json, 'tenants'),
      createdByUserId: Json.string(json, 'created_by_user_id'),
      lockVersion: Json.integer(json, 'lock_version'),
    );
  }

  bool get isOpen => status == TaskStatus.open;

  bool get hasInactiveAssignee =>
      assigneeUserId != null && assigneeActive == false;

  String get placeLabel => [?propertyName, ?unitReference].join(' · ');

  /// Jours de retard d'une tâche ouverte à la date [today] (0 si à jour).
  int daysLate(DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    final late = day.difference(dueOn).inDays;
    return isOpen && late > 0 ? late : 0;
  }
}

class const TaskTabCounts({
  required final int mine,
  required final int team,
  required final int overdue,
  required final int done,
}) {
  factory TaskTabCounts.fromJson(Map<String, Object?> json) => TaskTabCounts(
    mine: Json.integer(json, 'mine'),
    team: Json.integer(json, 'team'),
    overdue: Json.integer(json, 'overdue'),
    done: Json.integer(json, 'done'),
  );

  int of(TaskTab tab) => switch (tab) {
    TaskTab.mine => mine,
    TaskTab.team => team,
    TaskTab.overdue => overdue,
    TaskTab.done => done,
  };
}

class const TaskList({
  required final List<PlanningTask> tasks,
  required final TaskTabCounts counts,
}) {}

import '../../../../core/utils/json_reader.dart';
import 'housekeeping_enums.dart';

class const ChecklistItem({
  required final String id,
  required final String label,
  required final bool done,
}) {
  factory ChecklistItem.fromJson(Map<String, Object?> json) => ChecklistItem(
    id: Json.string(json, 'id'),
    label: Json.string(json, 'label'),
    done: Json.boolean(json, 'done'),
  );
}

class const TaskAssignee({
  required final String userId,
  required final bool active,
  final String? name,
}) {
  factory TaskAssignee.fromJson(Map<String, Object?> json) => TaskAssignee(
    userId: Json.string(json, 'user_id'),
    name: Json.stringOrNull(json, 'name'),
    active: Json.boolean(json, 'active'),
  );

  String get label => switch (name) {
    final value? when !active => '$value (inactif)',
    final value? => value,
    null => 'Ancien membre (inactif)',
  };
}

class const CleaningTask({
  required final String id,
  required final String reference,
  required final CleaningStatus status,
  required final CleaningType type,
  required final CleaningPriority priority,
  required final DateTime scheduledOn,
  required final String propertyId,
  required final String propertyName,
  required final String propertyCity,
  required final int checklistDone,
  required final int checklistTotal,
  final String? unitId,
  final String? unitReference,
  final TaskAssignee? assignee,
  final DateTime? assignedAt,
  final DateTime? startedAt,
  final DateTime? completedAt,
  final DateTime? inspectedAt,
  final String? inspectedByName,
  final int? durationMinutes,
  final String? notes,
  final List<ChecklistItem>? items,
}) {
  factory CleaningTask.fromJson(Map<String, Object?> json) {
    final property = Json.child(json, 'property');
    final unit = Json.childOrNull(json, 'unit');
    final assignee = Json.childOrNull(json, 'assignee');
    final inspectedBy = Json.childOrNull(json, 'inspected_by');
    final checklist = Json.child(json, 'checklist');
    final items = json['items'];
    return CleaningTask(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      status: CleaningStatus.parse(Json.string(json, 'status')),
      type: CleaningType.parse(Json.string(json, 'cleaning_type')),
      priority: CleaningPriority.parse(Json.string(json, 'priority')),
      scheduledOn: Json.day(json, 'scheduled_on'),
      propertyId: Json.string(property, 'id'),
      propertyName: Json.string(property, 'name'),
      propertyCity: Json.string(property, 'city'),
      unitId: unit == null ? null : Json.string(unit, 'id'),
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
      assignee: assignee == null ? null : TaskAssignee.fromJson(assignee),
      assignedAt: Json.dateOrNull(json, 'assigned_at'),
      startedAt: Json.dateOrNull(json, 'started_at'),
      completedAt: Json.dateOrNull(json, 'completed_at'),
      inspectedAt: Json.dateOrNull(json, 'inspected_at'),
      inspectedByName: inspectedBy == null
          ? null
          : Json.stringOrNull(inspectedBy, 'name'),
      durationMinutes: Json.integerOrNull(json, 'duration_minutes'),
      notes: Json.stringOrNull(json, 'notes'),
      checklistDone: Json.integer(checklist, 'done'),
      checklistTotal: Json.integer(checklist, 'total'),
      items: items == null
          ? null
          : [
              for (final entry in Json.list(items, 'checklist'))
                ChecklistItem.fromJson(Json.object(entry, 'élément')),
            ],
    );
  }

  String get unitLabel => unitReference ?? 'Logement entier';

  String get propertyLabel => '$propertyName · $propertyCity';

  String get assigneeLabel => assignee?.label ?? 'Non assigné';

  bool get isOpen =>
      status == CleaningStatus.pending || status == CleaningStatus.inProgress;

  bool get isChecklistEditable => status == CleaningStatus.inProgress;

  double get checklistRatio =>
      checklistTotal == 0 ? 0 : checklistDone / checklistTotal;

  bool matches(String term) {
    final needle = term.trim().toLowerCase();
    if (needle.isEmpty) return true;
    return [
      reference,
      unitLabel,
      propertyName,
      assigneeLabel,
    ].any((value) => value.toLowerCase().contains(needle));
  }
}

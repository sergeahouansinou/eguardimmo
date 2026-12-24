import '../../../../core/utils/json_reader.dart';
import 'incident_enums.dart';

class const IncidentUnit({
  required final String id,
  required final String reference,
  required final String propertyName,
  required final String city,
}) {
  factory IncidentUnit.fromJson(Map<String, Object?> json) => IncidentUnit(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    propertyName: Json.string(json, 'property_name'),
    city: Json.string(json, 'city'),
  );

  String get label => city.isEmpty ? reference : '$reference, $city';
}

class const Incident({
  required final String id,
  required final IncidentStatus status,
  required final IncidentPriority priority,
  required final String description,
  required final String zone,
  required final String element,
  required final String unitId,
  required final DateTime reportedOn,
  required final int taskCount,
  required final int lockVersion,
  final IncidentCondition? condition,
  final String? conditionNote,
  final IncidentUnit? unit,
  final String? reporterName,
  final DateTime? resolvedOn,
}) {
  factory Incident.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'unit');
    final reporter = Json.childOrNull(json, 'reporter');
    final condition = Json.stringOrNull(json, 'condition');
    return Incident(
      id: Json.string(json, 'id'),
      status: IncidentStatus.parse(Json.string(json, 'status')),
      priority: IncidentPriority.parse(Json.string(json, 'priority')),
      description: Json.string(json, 'description'),
      zone: Json.string(json, 'zone'),
      element: Json.string(json, 'element'),
      condition: condition == null ? null : IncidentCondition.parse(condition),
      conditionNote: Json.stringOrNull(json, 'condition_note'),
      unitId: Json.string(json, 'unit_id'),
      unit: unit == null ? null : IncidentUnit.fromJson(unit),
      reporterName: reporter == null ? null : Json.string(reporter, 'name'),
      reportedOn: Json.day(json, 'reported_on'),
      resolvedOn: json['resolved_on'] == null
          ? null
          : Json.day(json, 'resolved_on'),
      taskCount: Json.integer(json, 'task_count'),
      lockVersion: Json.integer(json, 'lock_version'),
    );
  }

  String get elementLabel => '$zone - $element';

  String get placeLabel =>
      unit == null ? elementLabel : '$elementLabel · ${unit!.label}';

  bool matches(String query) {
    final needle = query.trim().toLowerCase();
    return needle.isEmpty ||
        '$description $placeLabel'.toLowerCase().contains(needle);
  }
}

class const IncidentCounts({
  required final int pending,
  required final int inProgress,
  required final int resolved,
  required final int ignored,
  required final int cancelled,
  required final int total,
}) {
  factory IncidentCounts.fromJson(Map<String, Object?> json) => IncidentCounts(
    pending: Json.integer(json, 'pending'),
    inProgress: Json.integer(json, 'in_progress'),
    resolved: Json.integer(json, 'resolved'),
    ignored: Json.integer(json, 'ignored'),
    cancelled: Json.integer(json, 'cancelled'),
    total: Json.integer(json, 'total'),
  );
}

class const IncidentsPage({
  required final List<Incident> items,
  required final IncidentCounts counts,
}) {}

class const IncidentAddress({
  required final String line1,
  required final String postalCode,
  required final String city,
  final String? line2,
}) {
  factory IncidentAddress.fromJson(Map<String, Object?> json) =>
      IncidentAddress(
        line1: Json.string(json, 'line1'),
        line2: Json.stringOrNull(json, 'line2'),
        postalCode: Json.string(json, 'postal_code'),
        city: Json.string(json, 'city'),
      );
}

class const IncidentTask({
  required final String id,
  required final String title,
  required final String status,
  required final DateTime dueOn,
  final DateTime? doneOn,
  final String? assigneeName,
}) {
  factory IncidentTask.fromJson(Map<String, Object?> json) {
    final assignee = Json.childOrNull(json, 'assignee');
    return IncidentTask(
      id: Json.string(json, 'id'),
      title: Json.string(json, 'title'),
      status: Json.string(json, 'status'),
      dueOn: Json.day(json, 'due_on'),
      doneOn: json['done_on'] == null ? null : Json.day(json, 'done_on'),
      assigneeName: assignee == null ? null : Json.string(assignee, 'name'),
    );
  }

  bool get isOpen => status == 'open';
}

class const IncidentDetail({
  required final Incident incident,
  required final List<IncidentTask> tasks,
  final IncidentAddress? address,
}) {
  factory IncidentDetail.fromJson(Map<String, Object?> json) {
    final address = Json.childOrNull(json, 'address');
    return IncidentDetail(
      incident: Incident.fromJson(json),
      address: address == null ? null : IncidentAddress.fromJson(address),
      tasks: [
        for (final task in Json.list(json['tasks'], 'tâches'))
          IncidentTask.fromJson(Json.object(task, 'tâche')),
      ],
    );
  }
}

class const InspectionElement({
  required final String id,
  required final String inspectionId,
  required final String unitId,
  required final String zone,
  required final String element,
  final IncidentCondition? condition,
  final String? unitReference,
}) {
  factory InspectionElement.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'unit');
    final condition = Json.stringOrNull(json, 'condition');
    return InspectionElement(
      id: Json.string(json, 'id'),
      inspectionId: Json.string(json, 'inspection_id'),
      unitId: Json.string(json, 'unit_id'),
      zone: Json.string(json, 'zone'),
      element: Json.string(json, 'element'),
      condition: condition == null ? null : IncidentCondition.parse(condition),
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
    );
  }

  String get label => '$zone - $element';
}

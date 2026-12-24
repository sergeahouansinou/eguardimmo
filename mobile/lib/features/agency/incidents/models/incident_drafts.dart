import '../../../../core/utils/formatters.dart';
import 'incident.dart';
import 'incident_enums.dart';

class const IncidentDraft({
  required final InspectionElement element,
  required final IncidentPriority priority,
  required final String description,
}) {
  Map<String, Object?> toJson() => {
    'unit_id': element.unitId,
    'zone': element.zone,
    'element': element.element,
    'condition': ?element.condition?.key,
    'inspection_id': element.inspectionId,
    'inspection_element_id': element.id,
    'priority': priority.key,
    'description': description.trim(),
  };
}

class const CorrectiveTaskDraft({
  required final String title,
  required final DateTime dueOn,
  final String? assigneeUserId,
}) {
  Map<String, Object?> toJson() => {
    'title': title.trim(),
    'due_on': Formatters.isoDate(dueOn),
    'assignee_user_id': ?assigneeUserId,
  };
}

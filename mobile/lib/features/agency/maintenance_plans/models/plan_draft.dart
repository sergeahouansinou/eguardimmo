import '../../models/agency_intervention.dart';
import 'maintenance_plan.dart';

class const PlanDraft({
  required final String equipmentId,
  required final String title,
  final String description = '',
  final PlanFrequency? frequency,
  final InterventionPriority priority = InterventionPriority.normal,
  final int? estimatedMinutes,
  final String? assigneeUserId,
  final List<String> checklist = const [],
}) {
  Map<String, Object?> toJson() => {
    'equipment_id': equipmentId,
    'title': title.trim(),
    if (description.trim().isNotEmpty) 'description': description.trim(),
    'frequency': ?frequency?.key,
    'priority': priority.name,
    'estimated_minutes': ?estimatedMinutes,
    'assignee_user_id': ?assigneeUserId,
    if (checklist.isNotEmpty) 'checklist': checklist,
  };

  String get fingerprint => toJson().toString();
}

import '../../../../core/utils/formatters.dart';
import 'housekeeping_enums.dart';

class const CleaningDraft({
  required final String propertyId,
  required final CleaningType type,
  required final CleaningPriority priority,
  required final DateTime scheduledOn,
  final String? unitId,
  final String? assigneeUserId,
  final List<String> items = const [],
  final String notes = '',
}) {
  Map<String, Object?> toJson() => {
    'property_id': propertyId,
    'unit_id': ?unitId,
    'cleaning_type': type.key,
    'priority': priority.key,
    'scheduled_on': Formatters.isoDate(scheduledOn),
    'assignee_user_id': ?assigneeUserId,
    if (items.isNotEmpty) 'items': items,
    if (notes.trim().isNotEmpty) 'notes': notes.trim(),
  };
}

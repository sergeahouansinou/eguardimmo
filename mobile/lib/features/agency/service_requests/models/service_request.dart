import '../../../../core/utils/json_reader.dart';
import '../../models/agency_intervention.dart';
import 'request_enums.dart';

class const ServiceRequest({
  required final String id,
  required final String reference,
  required final InterventionStatus status,
  required final InterventionPriority priority,
  required final String title,
  required final String unitReference,
  required final DateTime reportedOn,
  final String? natureTermId,
  final DateTime? dueOn,
  final DateTime? completedOn,
}) {
  factory ServiceRequest.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'unit');
    return ServiceRequest(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      status: InterventionStatus.parse(Json.string(json, 'status')),
      priority: InterventionPriority.parse(Json.string(json, 'priority')),
      title: Json.string(json, 'title'),
      unitReference: unit == null ? '' : Json.string(unit, 'reference'),
      natureTermId: Json.stringOrNull(json, 'nature_term_id'),
      reportedOn: Json.day(json, 'reported_on'),
      dueOn: json['due_on'] == null ? null : Json.day(json, 'due_on'),
      completedOn: json['completed_on'] == null
          ? null
          : Json.day(json, 'completed_on'),
    );
  }

  bool isOverdue(DateTime today) =>
      dueOn != null && status.isOpenRequest && dueOn!.isBefore(today);
}

class const ServiceRequestsData({
  required final List<ServiceRequest> items,
  required final Map<String, String> natureLabels,
}) {
  String? natureOf(ServiceRequest request) =>
      natureLabels[request.natureTermId];
}

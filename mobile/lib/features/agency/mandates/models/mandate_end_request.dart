import '../../../../core/utils/json_reader.dart';
import 'mandate_enums.dart';

class const MandateEndRequest({
  required final String id,
  required final EndRequestStatus status,
  required final String? reason,
  required final DateTime requestedAt,
  required final DateTime? decidedAt,
  required final String? decisionNote,
}) {
  factory MandateEndRequest.fromJson(Map<String, Object?> json) =>
      MandateEndRequest(
        id: Json.string(json, 'id'),
        status: EndRequestStatus.parse(Json.string(json, 'status')),
        reason: Json.stringOrNull(json, 'reason'),
        requestedAt: Json.date(json, 'requested_at'),
        decidedAt: Json.dateOrNull(json, 'decided_at'),
        decisionNote: Json.stringOrNull(json, 'decision_note'),
      );

  bool get isPending => status == EndRequestStatus.pending;

  /// `data` vaut null tant que le propriétaire n'a jamais demandé la fin.
  static MandateEndRequest? parse(Object? body) {
    final data = Json.object(body, 'demande de fin')['data'];
    return data == null
        ? null
        : MandateEndRequest.fromJson(Json.object(data, 'demande de fin'));
  }
}

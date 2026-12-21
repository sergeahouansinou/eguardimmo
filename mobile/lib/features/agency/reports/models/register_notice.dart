import '../../../../core/models/address.dart';
import '../../../../core/utils/json_reader.dart';
import 'register_page.dart';

enum RegisterNoticeState(final String label) {
  toValidate('À valider'),
  acknowledged('Pris en compte'),
  inProgress('En cours'),
  done('Terminé');

  static RegisterNoticeState parse(String value) => switch (value) {
    'to_validate' => toValidate,
    'acknowledged' => acknowledged,
    'in_progress' => inProgress,
    'done' => done,
    _ => throw FormatException('État de préavis inconnu : $value'),
  };
}

class const RegisterExitInspection({
  required final String id,
  required final DateTime? performedOn,
  required final DateTime? publishedOn,
}) {
  factory RegisterExitInspection.fromJson(Map<String, Object?> json) =>
      RegisterExitInspection(
        id: Json.string(json, 'id'),
        performedOn: json['performed_on'] == null
            ? null
            : Json.day(json, 'performed_on'),
        publishedOn: json['published_on'] == null
            ? null
            : Json.day(json, 'published_on'),
      );
}

class const RegisterNotice({
  required final String id,
  required final bool isRequest,
  required final RegisterNoticeState state,
  required final String leaseId,
  required final String leaseReference,
  required final List<RegisterPerson> tenants,
  required final String? unitReference,
  required final String? propertyName,
  required final Address? address,
  required final RegisterPerson? mandant,
  required final DateTime? receivedOn,
  required final DateTime? departureOn,
  required final String? givenBy,
  required final String? reasonKey,
  required final int? noticeMonths,
  required final String? submittedBy,
  required final RegisterExitInspection? exitInspection,
}) {
  factory RegisterNotice.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final unit = Json.childOrNull(json, 'unit');
    final inspection = Json.childOrNull(json, 'exit_inspection');
    return RegisterNotice(
      id: Json.string(json, 'id'),
      isRequest: json['notice_request_id'] != null,
      state: RegisterNoticeState.parse(Json.string(json, 'state')),
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.string(lease, 'reference'),
      tenants: RegisterPerson.list(json, 'tenants'),
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
      propertyName: unit == null
          ? null
          : Json.string(Json.child(unit, 'property'), 'name'),
      address: unit == null ? null : Address.fromJsonOrNull(unit, 'address'),
      mandant: RegisterPerson.fromJsonOrNull(json, 'mandant'),
      receivedOn: json['received_on'] == null
          ? null
          : Json.day(json, 'received_on'),
      departureOn: json['departure_on'] == null
          ? null
          : Json.day(json, 'departure_on'),
      givenBy: Json.stringOrNull(json, 'given_by'),
      reasonKey: Json.stringOrNull(json, 'reason_key'),
      noticeMonths: Json.integerOrNull(json, 'notice_months'),
      submittedBy: Json.stringOrNull(json, 'submitted_by'),
      exitInspection: inspection == null
          ? null
          : RegisterExitInspection.fromJson(inspection),
    );
  }

  String get tenantsText => tenants.isEmpty
      ? 'Aucun locataire'
      : tenants.map((t) => t.displayName).join(', ');

  String? get givenByText => switch (givenBy) {
    'tenant' => 'Le locataire',
    'landlord' => 'Le bailleur',
    final other => other,
  };

  String? get reasonText {
    final key = reasonKey;
    if (key == null || key.isEmpty) return null;
    final spaced = key.replaceAll('_', ' ');
    return '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  }
}

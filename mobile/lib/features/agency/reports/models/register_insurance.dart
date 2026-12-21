import '../../../../core/models/address.dart';
import '../../../../core/utils/json_reader.dart';
import 'register_page.dart';

enum RegisterInsuranceState(final String label) {
  conforming('À jour'),
  expiring('Expire bientôt'),
  missing('Manquante');

  static RegisterInsuranceState parse(String value) => switch (value) {
    'conforming' => conforming,
    'expiring' => expiring,
    'missing' => missing,
    _ => throw FormatException('État d’assurance inconnu : $value'),
  };
}

class const RegisterInsuranceSummary({
  required final int total,
  required final int conforming,
  required final int missing,
  required final int expiring,
  required final int toProcess,
  required final int pendingSubmissions,
}) {
  factory RegisterInsuranceSummary.fromJson(Map<String, Object?> json) =>
      RegisterInsuranceSummary(
        total: Json.integer(json, 'total'),
        conforming: Json.integer(json, 'conforming'),
        missing: Json.integer(json, 'missing'),
        expiring: Json.integer(json, 'expiring'),
        toProcess: Json.integer(json, 'to_process'),
        pendingSubmissions: Json.integer(json, 'pending_submissions'),
      );
}

class const RegisterInsurance({
  required final String leaseId,
  required final String leaseReference,
  required final List<RegisterPerson> tenants,
  required final String unitReference,
  required final String propertyName,
  required final Address? address,
  required final String? insurer,
  required final DateTime? endsOn,
  required final RegisterInsuranceState state,
  required final bool rejected,
  required final bool pendingSubmission,
  required final DateTime? lastRemindedAt,
  required final DateTime? remindAvailableOn,
}) {
  factory RegisterInsurance.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final unit = Json.child(json, 'unit');
    return RegisterInsurance(
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.string(lease, 'reference'),
      tenants: RegisterPerson.list(json, 'tenants'),
      unitReference: Json.string(unit, 'reference'),
      propertyName: Json.string(Json.child(unit, 'property'), 'name'),
      address: Address.fromJsonOrNull(unit, 'address'),
      insurer: Json.stringOrNull(json, 'insurer'),
      endsOn: json['ends_on'] == null ? null : Json.day(json, 'ends_on'),
      state: RegisterInsuranceState.parse(Json.string(json, 'state')),
      rejected: Json.boolean(json, 'rejected'),
      pendingSubmission: json['pending_submission_id'] != null,
      lastRemindedAt: Json.dateOrNull(json, 'last_reminded_at'),
      remindAvailableOn: json['remind_available_on'] == null
          ? null
          : Json.day(json, 'remind_available_on'),
    );
  }

  String get tenantsText => tenants.isEmpty
      ? 'Aucun locataire'
      : tenants.map((t) => t.displayName).join(', ');
}

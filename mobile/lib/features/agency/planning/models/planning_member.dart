import '../../../../core/utils/json_reader.dart';
import 'planning_enums.dart';

class const PlanningMember({
  required final String memberId,
  required final String name,
  required final String role,
  required final MemberStatus status,
  required final bool isSelf,
  final String? userId,
}) {
  factory PlanningMember.fromJson(Map<String, Object?> json) => PlanningMember(
    memberId: Json.string(json, 'id'),
    userId: Json.stringOrNull(json, 'user_id'),
    name: [
      Json.stringOrNull(json, 'first_name'),
      Json.stringOrNull(json, 'last_name'),
    ].whereType<String>().join(' ').trim(),
    role: Json.string(json, 'role'),
    status: MemberStatus.parse(Json.string(json, 'status')),
    isSelf: Json.boolean(json, 'self'),
  );

  static const _roleLabels = {
    'owner': 'Propriétaire',
    'admin': 'Administrateur',
    'manager': 'Responsable',
    'accountant': 'Comptable',
  };

  bool get isAssignable => status == MemberStatus.active && userId != null;

  String get roleLabel => _roleLabels[role] ?? role;
}

class const PlanningContact({
  required final String id,
  required final String name,
}) {
  factory PlanningContact.fromJson(Map<String, Object?> json) =>
      PlanningContact(
        id: Json.string(json, 'id'),
        name: Json.string(json, 'display_name'),
      );
}

class const PlanningUnit({
  required final String id,
  required final String reference,
  required final String propertyId,
}) {
  factory PlanningUnit.fromJson(Map<String, Object?> json) => PlanningUnit(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    propertyId: Json.string(Json.child(json, 'property'), 'id'),
  );
}

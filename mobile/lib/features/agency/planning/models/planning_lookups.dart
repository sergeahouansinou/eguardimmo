import 'planning_member.dart';
import 'planning_parts.dart';

/// Données de référence d'un formulaire : membres actifs de l'équipe (les
/// seuls assignables) et biens de l'agence.
class const PlanningLookups({
  required final List<PlanningMember> members,
  required final List<NamedRef> properties,
}) {
  List<PlanningMember> get assignable => [
    for (final member in members)
      if (member.isAssignable) member,
  ];

  PlanningMember? get self {
    for (final member in members) {
      if (member.isSelf) return member;
    }
    return null;
  }

  PlanningMember? byUser(String? userId) {
    if (userId == null) return null;
    for (final member in members) {
      if (member.userId == userId) return member;
    }
    return null;
  }
}

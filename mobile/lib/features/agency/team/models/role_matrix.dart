import '../../../../core/utils/json_reader.dart';
import 'domain_labels.dart';
import 'team_enums.dart';

enum AccessLevel(final String wire, final String label) {
  none('none', 'Aucun'),
  read('read', 'Lecture'),
  prepare('prepare', 'Préparation'),
  write('write', 'Écriture'),
  writeTwoFactor('write_two_factor', 'Écriture avec double authentification');

  static AccessLevel? tryParse(String wire) {
    for (final level in values) {
      if (level.wire == wire) return level;
    }
    return null;
  }

  static String labelOf(String wire) => tryParse(wire)?.label ?? wire;

  bool get writes => this == write || this == writeTwoFactor;
}

class const RoleDomain({
  required final String key,
  required final Map<String, String> levels,
  required final bool twoFactor,
}) {
  factory RoleDomain.fromJson(Map<String, Object?> json) {
    final levels = Json.child(json, 'levels');
    return RoleDomain(
      key: Json.string(json, 'key'),
      levels: {for (final role in levels.keys) role: Json.string(levels, role)},
      twoFactor: Json.boolean(json, 'two_factor'),
    );
  }

  String get label => DomainLabels.of(key);

  String levelFor(String role) => levels[role] ?? AccessLevel.none.wire;
}

class const RoleMatrix({
  required final String currentRole,
  required final List<RoleDomain> domains,
}) {
  static const _teamDomain = 'team';

  factory RoleMatrix.fromJson(Map<String, Object?> json) => RoleMatrix(
    currentRole: Json.string(json, 'current_role'),
    domains: [
      for (final entry in Json.list(json['domains'], 'domains'))
        RoleDomain.fromJson(Json.object(entry, 'domaine')),
    ],
  );

  String get currentRoleLabel => MemberRole.labelOf(currentRole);

  bool get canManageTeam {
    for (final domain in domains) {
      if (domain.key != _teamDomain) continue;
      return AccessLevel.tryParse(domain.levelFor(currentRole))?.writes ??
          false;
    }
    return false;
  }
}

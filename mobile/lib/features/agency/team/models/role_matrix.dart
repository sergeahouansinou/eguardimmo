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

  bool get modifies => this != none && this != read;

  /// Niveau d'un éditeur à deux cases : 0 aucun, 1 lecture, 2 modification
  /// (préparation comprise).
  int get editorLevel => switch (this) {
    none => 0,
    read => 1,
    _ => 2,
  };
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

  AccessLevel accessOf(String role) =>
      AccessLevel.tryParse(levelFor(role)) ?? AccessLevel.none;

  bool get modifiable => levels.values.any(
    (wire) => AccessLevel.tryParse(wire)?.modifies ?? false,
  );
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

  int get total => domains.length;

  int accessCount(String role) => domains
      .where((domain) => domain.accessOf(role) != AccessLevel.none)
      .length;

  bool get canManageTeam {
    for (final domain in domains) {
      if (domain.key != _teamDomain) continue;
      return AccessLevel.tryParse(domain.levelFor(currentRole))?.writes ??
          false;
    }
    return false;
  }
}

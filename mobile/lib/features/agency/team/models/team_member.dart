import '../../../../core/utils/json_reader.dart';
import 'team_enums.dart';

class const TeamMember({
  required final String id,
  required final String firstName,
  required final String lastName,
  required final String email,
  required final MemberRole role,
  required final MemberStatus status,
  required final TwoFactorState twoFactor,
  required final bool isSelf,
  required final bool wholeAgency,
  final DateTime? lastLoginAt,
  final DateTime? invitedAt,
  final DateTime? joinedAt,
  final String? message,
  final Civility? civility,
  final String? jobTitle,
}) {
  factory TeamMember.fromJson(Map<String, Object?> json) {
    final scope = Json.child(json, 'scope');
    return TeamMember(
      id: Json.string(json, 'id'),
      firstName: Json.string(json, 'first_name'),
      lastName: Json.string(json, 'last_name'),
      email: Json.string(json, 'email'),
      role: MemberRole.parse(Json.string(json, 'role')),
      status: MemberStatus.parse(Json.string(json, 'status')),
      twoFactor: TwoFactorState.parse(Json.string(json, 'two_factor')),
      isSelf: Json.boolean(json, 'self'),
      wholeAgency: Json.string(scope, 'type') == 'all',
      lastLoginAt: Json.dateOrNull(json, 'last_login_at'),
      invitedAt: Json.dateOrNull(json, 'invited_at'),
      joinedAt: Json.dateOrNull(json, 'joined_at'),
      message: Json.stringOrNull(json, 'message'),
      civility: Civility.parse(Json.stringOrNull(json, 'civility')),
      jobTitle: Json.stringOrNull(json, 'job_title'),
    );
  }

  String get fullName => '$firstName $lastName'.trim();

  bool get isOwner => role == MemberRole.owner;

  bool get canChangeRole => !isOwner && !isSelf;
}

class const TeamRoster({
  required final List<TeamMember> members,
  required final int? seatLimit,
  required final bool twoFactorRequired,
}) {
  factory TeamRoster.fromJson(Object? body) {
    final root = Json.object(body, 'équipe');
    final meta = Json.child(root, 'meta');
    if (!meta.containsKey('seat_limit')) {
      throw const FormatException('« seat_limit » absent');
    }
    return TeamRoster(
      members: [
        for (final entry in Json.list(root['data'], 'équipe.data'))
          TeamMember.fromJson(Json.object(entry, 'membre')),
      ],
      seatLimit: Json.integerOrNull(meta, 'seat_limit'),
      twoFactorRequired: Json.boolean(meta, 'two_factor_required'),
    );
  }

  TeamMember? byId(String id) {
    for (final member in members) {
      if (member.id == id) return member;
    }
    return null;
  }

  TeamMember? get self {
    for (final member in members) {
      if (member.isSelf) return member;
    }
    return null;
  }

  TeamRoster upsert(TeamMember member) {
    final next = [
      for (final current in members)
        if (current.id != member.id) current,
      member,
    ]..sort(_byRoleThenName);
    return _with(next);
  }

  TeamRoster without(String id) => _with([
    for (final member in members)
      if (member.id != id) member,
  ]);

  TeamRoster _with(List<TeamMember> next) => TeamRoster(
    members: next,
    seatLimit: seatLimit,
    twoFactorRequired: twoFactorRequired,
  );

  static int _byRoleThenName(TeamMember a, TeamMember b) {
    final byRole = a.role.index.compareTo(b.role.index);
    return byRole != 0
        ? byRole
        : a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
  }
}

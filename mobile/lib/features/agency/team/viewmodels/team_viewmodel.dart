import '../../../../core/state/async_view_model.dart';
import '../models/role_matrix.dart';
import '../models/team_commands.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';
import '../services/team_service.dart';

class TeamViewModel(
  final TeamService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<TeamRoster> {
  MemberStatus? _filter;
  bool _busy = false;

  MemberStatus? get filter => _filter;

  bool get busy => _busy;

  List<TeamMember> get visibleMembers {
    final members = state.dataOrNull?.members ?? const <TeamMember>[];
    final wanted = _filter;
    return wanted == null
        ? members
        : [
            for (final member in members)
              if (member.status == wanted) member,
          ];
  }

  void setFilter(MemberStatus? status) {
    _filter = status;
    notifySafely();
  }

  @override
  void resetForKeyChange() => _filter = null;

  @override
  Future<TeamRoster> fetch() => _service.roster(organization);

  Future<TeamMember> invite(InviteCommand command) =>
      _write(() => _service.invite(organization, command));

  Future<TeamMember> changeRole(TeamMember member, MemberRole role) =>
      _write(() => _service.changeRole(organization, member.id, role));

  Future<TeamMember> resendInvitation(TeamMember member) =>
      _write(() => _service.resendInvitation(organization, member.id));

  Future<TeamMember> deactivate(TeamMember member) =>
      _write(() => _service.deactivate(organization, member.id));

  Future<TeamMember> reactivate(TeamMember member) =>
      _write(() => _service.reactivate(organization, member.id));

  Future<TeamMember> updateProfile(ProfileCommand command) =>
      _write(() => _service.updateProfile(organization, command));

  Future<void> remove(TeamMember member) async {
    await _guarded(() => _service.remove(organization, member.id));
    final current = state.dataOrNull;
    if (current != null) replaceData(current.without(member.id));
  }

  Future<TeamMember> _write(Future<TeamMember> Function() action) async {
    final member = await _guarded(action);
    final current = state.dataOrNull;
    if (current != null) replaceData(current.upsert(member));
    return member;
  }

  Future<T> _guarded<T>(Future<T> Function() action) async {
    _busy = true;
    notifySafely();
    try {
      return await action();
    } finally {
      _busy = false;
      notifySafely();
    }
  }
}

class TeamRightsViewModel(
  final TeamService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<RoleMatrix> {
  @override
  Future<RoleMatrix> fetch() => _service.roles(organization);
}

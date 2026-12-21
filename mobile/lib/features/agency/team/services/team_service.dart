import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/role_matrix.dart';
import '../models/team_commands.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';

class const TeamService(final ApiClient _api) {
  String _members(String organization) =>
      '/org/${PathIds.segment(organization)}/members';

  String _member(String organization, String id) =>
      '${_members(organization)}/${PathIds.uuid(id)}';

  TeamMember _read(Object? body) =>
      TeamMember.fromJson(Json.data(body, 'membre'));

  Future<TeamRoster> roster(String organization) async =>
      TeamRoster.fromJson(await _api.get(_members(organization)));

  Future<RoleMatrix> roles(String organization) async => RoleMatrix.fromJson(
    Json.data(
      await _api.get('/org/${PathIds.segment(organization)}/roles'),
      'droits',
    ),
  );

  Future<TeamMember> invite(String organization, InviteCommand command) async =>
      _read(await _api.post(_members(organization), body: command.toJson()));

  Future<TeamMember> changeRole(
    String organization,
    String id,
    MemberRole role,
  ) async => _read(
    await _api.patch(_member(organization, id), body: {'role': role.wire}),
  );

  Future<void> remove(String organization, String id) async {
    await _api.delete(_member(organization, id));
  }

  Future<TeamMember> resendInvitation(String organization, String id) async =>
      _read(await _api.post('${_member(organization, id)}/invitation'));

  Future<TeamMember> deactivate(String organization, String id) async =>
      _read(await _api.post('${_member(organization, id)}/deactivation'));

  Future<TeamMember> reactivate(String organization, String id) async =>
      _read(await _api.delete('${_member(organization, id)}/deactivation'));

  Future<TeamMember> updateProfile(
    String organization,
    ProfileCommand command,
  ) async => _read(
    await _api.patch(
      '/org/${PathIds.segment(organization)}/profile',
      body: command.toJson(),
    ),
  );
}

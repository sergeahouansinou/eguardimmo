import 'package:flutter/widgets.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_pages.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';
import 'screens/invitations_screen.dart';
import 'screens/invite_screen.dart';
import 'screens/member_access_screen.dart';
import 'screens/member_detail_screen.dart';
import 'screens/member_new_screen.dart';
import 'screens/role_form_screen.dart';
import 'screens/roles_screen.dart';
import 'screens/team_screen.dart';
import 'widgets/team_scope.dart';

Widget? agencyTeamPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyTeam => _gated(const TeamScreen()),
  RouteName.agencyMember => resourcePage(
    arguments,
    (id) => _gated(MemberDetailScreen(memberId: id)),
  ),
  RouteName.agencyMemberNew => _gated(const MemberNewScreen()),
  RouteName.agencyInvitations => _gated(const InvitationsScreen()),
  RouteName.agencyInvite => _gated(const InviteScreen()),
  RouteName.agencyRoles => _gated(const RolesScreen()),
  RouteName.agencyRoleForm => _gated(const RoleFormScreen()),
  RouteName.agencyMemberAccess => resourcePage(
    arguments,
    (id) => _gated(MemberAccessScreen(memberId: id)),
  ),
  _ => null,
};

Widget _gated(Widget screen) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (_, organization) =>
        TeamScope(organization: organization, child: screen),
  ),
);

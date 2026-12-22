import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/route_error_screen.dart';
import 'package:eguardimmo/features/agency/team/team_routes.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = '0198a000-0000-7000-8000-000000000002';

void main() {
  test('seules les routes de l’équipe sont reconnues', () {
    expect(agencyTeamPage(RouteName.agencyHome, null), isNull);
    for (final name in [
      RouteName.agencyTeam,
      RouteName.agencyMemberNew,
      RouteName.agencyInvitations,
      RouteName.agencyInvite,
      RouteName.agencyRoles,
      RouteName.agencyRoleForm,
    ]) {
      expect(agencyTeamPage(name, null), isNotNull, reason: name);
    }
  });

  test('les écrans d’un membre exigent un identifiant valide', () {
    for (final name in [RouteName.agencyMember, RouteName.agencyMemberAccess]) {
      expect(agencyTeamPage(name, null), isA<RouteErrorScreen>(), reason: name);
      expect(
        agencyTeamPage(name, const ResourceArgs('x/../y')),
        isA<RouteErrorScreen>(),
        reason: name,
      );
      expect(
        agencyTeamPage(name, const ResourceArgs(_id)),
        isNotNull,
        reason: name,
      );
    }
  });
}

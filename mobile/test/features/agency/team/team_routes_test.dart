import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/route_error_screen.dart';
import 'package:eguardimmo/features/agency/team/team_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('seules les routes de l’équipe sont reconnues', () {
    expect(agencyTeamPage(RouteName.agencyHome, null), isNull);
    expect(agencyTeamPage(RouteName.agencyTeam, null), isNotNull);
  });

  test('le détail d’un membre exige un identifiant valide', () {
    expect(
      agencyTeamPage(RouteName.agencyMember, null),
      isA<RouteErrorScreen>(),
    );
    expect(
      agencyTeamPage(RouteName.agencyMember, const ResourceArgs('x/../y')),
      isA<RouteErrorScreen>(),
    );
    expect(
      agencyTeamPage(
        RouteName.agencyMember,
        const ResourceArgs('0198a000-0000-7000-8000-000000000002'),
      ),
      isNotNull,
    );
  });
}

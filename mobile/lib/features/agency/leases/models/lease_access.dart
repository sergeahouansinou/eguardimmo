import '../../models/agency_access.dart';

abstract final class LeaseAccess() {
  static const _team = {'owner', 'admin', 'manager'};

  static bool canWrite(AgencyAccess? access) =>
      access != null && _team.contains(access.role);
}

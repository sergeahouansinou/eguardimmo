import '../../models/agency_access.dart';

abstract final class VisitAccess() {
  static const _writers = {'owner', 'admin', 'manager'};

  static bool canWrite(AgencyAccess? access) =>
      access != null && _writers.contains(access.role);

  static bool isReadOnly(AgencyAccess? access) =>
      access != null && !_writers.contains(access.role);
}

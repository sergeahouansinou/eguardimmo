import '../../models/agency_access.dart';

extension PropertiesRights on AgencyAccess {
  bool get canEditProperties =>
      const {'owner', 'admin', 'manager'}.contains(role);
}

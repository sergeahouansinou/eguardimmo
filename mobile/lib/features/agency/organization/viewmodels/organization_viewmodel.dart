import 'dart:typed_data';

import '../../../../core/state/async_view_model.dart';
import '../models/legal_identity.dart';
import '../models/organization.dart';
import '../models/organization_snapshot.dart';
import '../services/organization_service.dart';

class OrganizationViewModel(
  final OrganizationService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<OrganizationSnapshot> {
  @override
  Future<OrganizationSnapshot> fetch() => _service.snapshot(organization);

  Future<Organization> updateTimezone(String timezone) =>
      _apply(_service.updateTimezone(organization, timezone));

  Future<Organization> requireTwoFactor(bool enabled) =>
      _apply(_service.requireTwoFactor(organization, enabled));

  Future<Organization> uploadLogo(
    Uint8List bytes, {
    required String mimeType,
  }) => _apply(_service.uploadLogo(organization, bytes, mimeType: mimeType));

  Future<Organization> removeLogo() =>
      _apply(_service.removeLogo(organization));

  Future<LegalIdentity> saveLegalIdentity(LegalIdentity identity) async {
    final saved = await _service.saveLegalIdentity(organization, identity);
    final current = state.dataOrNull;
    if (current != null) replaceData(current.withLegalIdentity(saved));
    return saved;
  }

  Future<Organization> _apply(Future<Organization> write) async {
    final updated = await write;
    final current = state.dataOrNull;
    if (current != null) replaceData(current.withOrganization(updated));
    return updated;
  }
}

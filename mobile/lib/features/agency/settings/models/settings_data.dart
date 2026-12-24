import '../../organization/models/legal_identity.dart';
import '../../organization/models/organization.dart';
import '../../organization/models/organization_snapshot.dart';
import 'settings_bundle.dart';

/// Tout ce que montrent les écrans de paramètres : les six sections, et
/// l'organisation (pays, devise, fuseau), son identité légale et le rôle de la
/// personne, qui portent le reste de l'écran « Général ».
class const SettingsData({
  required final SettingsBundle bundle,
  required final OrganizationSnapshot snapshot,
}) {
  Organization get organization => snapshot.organization;

  LegalIdentity? get legalIdentity => snapshot.legalIdentity;

  /// Indication d'affichage : le serveur refuse l'écriture aux autres rôles.
  bool get canEdit => snapshot.canEdit;

  SettingsData withBundle(SettingsBundle bundle) =>
      SettingsData(bundle: bundle, snapshot: snapshot);

  SettingsData withOrganization(Organization organization) => SettingsData(
    bundle: bundle,
    snapshot: snapshot.withOrganization(organization),
  );

  SettingsData withLegalIdentity(LegalIdentity identity) => SettingsData(
    bundle: bundle,
    snapshot: snapshot.withLegalIdentity(identity),
  );
}

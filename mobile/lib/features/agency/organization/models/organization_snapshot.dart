import 'legal_identity.dart';
import 'organization.dart';

/// Tout ce que l'écran affiche : l'organisation, son identité légale (null
/// tant que l'agence ne l'a pas renseignée) et le rôle de la personne.
class const OrganizationSnapshot({
  required final Organization organization,
  required final LegalIdentity? legalIdentity,
  required final String role,
}) {
  static const writerRoles = {'owner', 'admin'};

  /// Indication d'affichage : le serveur refuse l'écriture aux autres rôles.
  bool get canEdit => writerRoles.contains(role);

  OrganizationSnapshot withOrganization(Organization organization) =>
      OrganizationSnapshot(
        organization: organization,
        legalIdentity: legalIdentity,
        role: role,
      );

  OrganizationSnapshot withLegalIdentity(LegalIdentity legalIdentity) =>
      OrganizationSnapshot(
        organization: organization,
        legalIdentity: legalIdentity,
        role: role,
      );
}

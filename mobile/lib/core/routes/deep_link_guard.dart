import 'app_location.dart';
import 'app_routes.dart';
import 'route_args.dart';

/// Tout lien entrant (lien profond, route inconnue) passe ici : seuls les
/// chemins connus et aux paramètres bien formés sont acceptés, le reste mène
/// à l'accueil. Aucune URL ni aucun schéma reçu n'est suivi tel quel.
abstract final class DeepLinkGuard() {
  static const _fixedPaths = {
    RouteName.explore,
    RouteName.listings,
    RouteName.videos,
    RouteName.map,
    RouteName.stays,
    RouteName.messages,
    RouteName.account,
    RouteName.agencies,
    RouteName.favorites,
    RouteName.login,
    RouteName.register,
    RouteName.forgotPassword,
    RouteName.tenantHome,
    RouteName.tenantRent,
    RouteName.tenantRequests,
    RouteName.tenantNewRequest,
    RouteName.tenantDocuments,
    RouteName.ownerHome,
    RouteName.ownerPayouts,
    RouteName.ownerStatement,
    RouteName.ownerProperties,
    RouteName.ownerDocuments,
    RouteName.ownerTax,
    RouteName.agencyHome,
    RouteName.agencyUnpaid,
    RouteName.agencyInterventions,
    RouteName.agencyPortfolio,
    RouteName.agencyMenu,
    RouteName.agencyMessages,
    RouteName.notifications,
    RouteName.accountNotificationPrefs,
    RouteName.accountProfile,
    RouteName.accountSecurity,
    RouteName.accountPassword,
    RouteName.accountTwoFactor,
    RouteName.accountDevices,
    RouteName.accountPrivacy,
    RouteName.accountDisplay,
    RouteName.accountHelp,
    RouteName.accountProfileEdit,
    RouteName.accountSettings,
    RouteName.accountCountry,
    RouteName.accountAbout,
    RouteName.accountPayments,
    RouteName.accountBookingHistory,
    RouteName.accountBookingsToPay,
    RouteName.accountVisitHistory,
    RouteName.accountDeletion,
    RouteName.spaceChoice,
    RouteName.proDiscovery,
    RouteName.proRequest,
    RouteName.ownershipTransfer,
    RouteName.leaseSignature,
    RouteName.invitations,
    RouteName.agencyAccount,
    RouteName.agencyOrganization,
    RouteName.agencyTeam,
    RouteName.agencySubscription,
    RouteName.agencyActivity,
    RouteName.agencyAgencies,
    RouteName.agencyAgencyNew,
    RouteName.agencyMemberNew,
    RouteName.agencyInvitations,
    RouteName.agencyInvite,
    RouteName.agencyRoles,
    RouteName.agencySettings,
    RouteName.agencySettingsGeneral,
    RouteName.agencySettingsBilling,
    RouteName.agencySettingsCharges,
    RouteName.agencySettingsDeposit,
    RouteName.agencySettingsIrl,
    RouteName.agencySettingsNotifications,
    RouteName.agencyTransfer,
    RouteName.agencyCampaigns,
    RouteName.agencyNewCampaign,
    RouteName.agencyTenantsHome,
    RouteName.agencyRecoveryHome,
    RouteName.agencyAgedBalance,
    RouteName.agencyPropertiesHome,
    RouteName.agencyUnitsHome,
    RouteName.agencyPlacesHome,
    RouteName.agencyStockHome,
    RouteName.agencyLeasesHome,
    RouteName.agencyVisitsHome,
    RouteName.agencyListingsHome,
    RouteName.agencyMaintenanceHome,
    RouteName.agencyTenantRequests,
    RouteName.agencyQuotes,
    RouteName.agencySuppliers,
    RouteName.agencyPlanningHome,
    RouteName.agencyTasks,
    RouteName.agencyMoneyHome,
    RouteName.agencyDocumentsHome,
    RouteName.agencyInspections,
    RouteName.agencyMandatesHome,
    RouteName.agencyLeadsHome,
    RouteName.agencyReservationsHome,
    RouteName.agencyReportsHome,
    RouteName.newConversation,
    RouteName.support,
    RouteName.newSupportTicket,
  };

  static AppLocation? resolve(Uri uri) {
    if (_fixedPaths.contains(uri.path)) return AppLocation(uri.path);
    return switch (_segments(uri)) {
      ['mot-de-passe', 'nouveau'] => _resetPassword(uri),
      ['annonces', final ref] => _listing(ref),
      ['agences', final ref] => _agency(ref),
      ['profil', 'locataire', 'loyers', final id] => _resource(
        RouteName.tenantInstallment,
        id,
      ),
      ['profil', 'locataire', 'demandes', final id] => _resource(
        RouteName.tenantRequest,
        id,
      ),
      ['profil', 'agence', 'interventions', final id] => _resource(
        RouteName.agencyIntervention,
        id,
      ),
      ['profil', 'agence', 'locataires', 'fiche', final id] => _resource(
        RouteName.agencyTenant,
        id,
      ),
      ['profil', 'agence', 'recouvrement', 'dossier', final id] => _resource(
        RouteName.agencyRecoveryCase,
        id,
      ),
      ['compte', 'transfert-propriete', final id] => _resource(
        RouteName.ownershipTransfer,
        id,
      ),
      ['compte', 'signature-bail', final id] => _resource(
        RouteName.leaseSignature,
        id,
      ),
      ['messages', 'conversations', final id] => _resource(
        RouteName.conversation,
        id,
      ),
      ['messages', 'support', final id] => _resource(
        RouteName.supportTicket,
        id,
      ),
      _ => null,
    };
  }

  static bool isAllowed(Uri uri) => resolve(uri) != null;

  /// `pathSegments` décode à la demande et lève sur un encodage invalide.
  static List<String>? _segments(Uri uri) {
    try {
      return uri.pathSegments;
    } on FormatException {
      return null;
    }
  }

  static AppLocation? _resetPassword(Uri uri) {
    final args = ResetPasswordArgs(
      uri.queryParameters['email'] ?? '',
      uri.queryParameters['jeton'] ?? '',
    );
    return args.isValid ? AppLocation(RouteName.newPassword, args) : null;
  }

  static AppLocation? _listing(String ref) {
    final args = ListingArgs(ref);
    return args.isValid ? AppLocation(RouteName.listing, args) : null;
  }

  static AppLocation? _agency(String ref) {
    final args = AgencyArgs(ref);
    return args.isValid ? AppLocation(RouteName.agency, args) : null;
  }

  static AppLocation? _resource(String name, String id) {
    final args = ResourceArgs(id);
    return args.isValid ? AppLocation(name, args) : null;
  }
}

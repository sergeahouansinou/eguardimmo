import 'package:flutter/widgets.dart';

import '../../features/account/account_routes.dart';
import '../../features/agency/agency_routes.dart';
import '../../features/agency/campaigns/campaigns_routes.dart';
import '../../features/agency/contracts/contracts_route_names.dart';
import '../../features/agency/equipment/equipment_route_names.dart';
import '../../features/agency/housekeeping/housekeeping_routes.dart';
import '../../features/agency/incidents/incidents_route_names.dart';
import '../../features/agency/inspections/inspections_route_names.dart';
import '../../features/agency/maintenance/maintenance_route_names.dart';
import '../../features/agency/maintenance_plans/maintenance_plans_route_names.dart';
import '../../features/agency/money/money_routes.dart';
import '../../features/agency/organization/agencies_routes.dart';
import '../../features/agency/organization/organization_routes.dart';
import '../../features/agency/planning/planning_route_names.dart';
import '../../features/agency/service_requests/service_requests_route_names.dart';
import '../../features/agency/settings/settings_routes.dart';
import '../../features/agency/subscription/subscription_routes.dart';
import '../../features/agency/team/team_routes.dart';
import '../../features/auth/auth_routes.dart';
import '../../features/invitations/invitations_routes.dart';
import '../../features/lease_signature/lease_signature_routes.dart';
import '../../features/messages/messages_routes.dart';
import '../../features/notifications/notifications_routes.dart';
import '../../features/owner/owner_routes.dart';
import '../../features/ownership_transfer/ownership_transfer_routes.dart';
import '../../features/pro_application/pro_routes.dart';
import '../../features/sebook/sebook_routes.dart';
import '../../features/support/support_routes.dart';
import '../../features/tenant/tenant_routes.dart';
import '../widgets/app_shell.dart';
import 'app_location.dart';
import 'app_routes.dart';
import 'app_tab.dart';
import 'deep_link_guard.dart';
import 'page_routes.dart';
import 'route_error_screen.dart';

/// Les pages appartiennent aux features ; ce gestionnaire les assemble,
/// porte la hiérarchie des écrans et filtre les liens entrants.
abstract final class RouterManager() {
  static const _home = AppLocation(RouteName.explore);

  static const _parents = {
    RouteName.listing: RouteName.explore,
    RouteName.listingPhotos: RouteName.listing,
    RouteName.listingReviews: RouteName.listing,
    RouteName.agencies: RouteName.explore,
    RouteName.agency: RouteName.agencies,
    RouteName.agencyReviews: RouteName.agency,
    RouteName.favorites: RouteName.account,
    RouteName.login: RouteName.explore,
    RouteName.tenantInstallment: RouteName.tenantRent,
    RouteName.tenantNewRequest: RouteName.tenantRequests,
    RouteName.tenantRequest: RouteName.tenantRequests,
    RouteName.tenantPayments: RouteName.tenantRent,
    RouteName.tenantPayRent: RouteName.tenantRent,
    RouteName.tenantLease: RouteName.tenantHome,
    RouteName.ownerProperty: RouteName.ownerProperties,
    RouteName.ownerStatementDetail: RouteName.ownerStatement,
    RouteName.ownerPayout: RouteName.ownerPayouts,
    RouteName.agencyIntervention: RouteName.agencyInterventions,
    RouteName.agencyUnpaidItem: RouteName.agencyUnpaid,
    RouteName.agencyProperty: RouteName.agencyPortfolio,
    RouteName.agencyLease: RouteName.agencyPortfolio,
    RouteName.agencyAccount: RouteName.agencyMenu,
    RouteName.agencyMessages: RouteName.agencyMenu,
    RouteName.agencyOrganization: RouteName.agencyMenu,
    RouteName.agencyTeam: RouteName.agencyOrganization,
    RouteName.agencyMember: RouteName.agencyTeam,
    RouteName.agencySubscription: RouteName.agencyOrganization,
    RouteName.agencyActivity: RouteName.agencyOrganization,
    RouteName.agencyAgencies: RouteName.agencyMenu,
    RouteName.agencyAgencyNew: RouteName.agencyAgencies,
    RouteName.agencyAgencyEdit: RouteName.agencyAgencies,
    RouteName.agencyMemberNew: RouteName.agencyTeam,
    RouteName.agencyInvitations: RouteName.agencyTeam,
    RouteName.agencyInvite: RouteName.agencyTeam,
    RouteName.agencyRoles: RouteName.agencyTeam,
    RouteName.agencyMemberAccess: RouteName.agencyMember,
    RouteName.agencySettings: RouteName.agencyOrganization,
    RouteName.agencySettingsGeneral: RouteName.agencySettings,
    RouteName.agencySettingsBilling: RouteName.agencySettings,
    RouteName.agencySettingsCharges: RouteName.agencySettings,
    RouteName.agencySettingsDeposit: RouteName.agencySettings,
    RouteName.agencySettingsIrl: RouteName.agencySettings,
    RouteName.agencySettingsNotifications: RouteName.agencySettings,
    RouteName.agencyTransfer: RouteName.agencyOrganization,
    RouteName.agencyCampaigns: RouteName.agencyMenu,
    RouteName.agencyCampaign: RouteName.agencyCampaigns,
    RouteName.agencyNewCampaign: RouteName.agencyCampaigns,
    RouteName.notifications: RouteName.account,
    RouteName.accountProfile: RouteName.account,
    RouteName.accountSecurity: RouteName.account,
    RouteName.accountPassword: RouteName.accountSecurity,
    RouteName.accountTwoFactor: RouteName.accountSecurity,
    RouteName.accountDevices: RouteName.accountSecurity,
    RouteName.accountNotificationPrefs: RouteName.account,
    RouteName.accountPrivacy: RouteName.account,
    RouteName.accountHelp: RouteName.account,
    RouteName.accountDisplay: RouteName.account,
    RouteName.accountProfileEdit: RouteName.accountProfile,
    RouteName.accountSettings: RouteName.account,
    RouteName.accountCountry: RouteName.accountSettings,
    RouteName.accountAbout: RouteName.account,
    RouteName.accountPayments: RouteName.account,
    RouteName.accountBookingHistory: RouteName.account,
    RouteName.accountBookingsToPay: RouteName.accountBookingHistory,
    RouteName.accountVisitHistory: RouteName.account,
    RouteName.ownershipTransfer: RouteName.account,
    RouteName.leaseSignature: RouteName.account,
    RouteName.invitations: RouteName.account,
    RouteName.accountDeletion: RouteName.accountProfile,
    RouteName.spaceChoice: RouteName.accountProfile,
    RouteName.proDiscovery: RouteName.account,
    RouteName.proAssistant: RouteName.proDiscovery,
    RouteName.proRequest: RouteName.account,
    RouteName.agencyTenantsHome: RouteName.agencyHome,
    RouteName.agencyTenant: RouteName.agencyTenantsHome,
    RouteName.agencyTenantNew: RouteName.agencyTenantsHome,
    RouteName.agencyTenantEdit: RouteName.agencyTenantsHome,
    RouteName.agencyTenantImport: RouteName.agencyTenantsHome,
    RouteName.agencyTenantOpeningBalance: RouteName.agencyTenant,
    RouteName.agencyTenantReceipts: RouteName.agencyTenant,
    RouteName.agencyLeasePropertyChoice: RouteName.agencyLeasesHome,
    RouteName.agencyRecoveryHome: RouteName.agencyHome,
    RouteName.agencyRecoveryCase: RouteName.agencyRecoveryHome,
    RouteName.agencyRecoveryOpen: RouteName.agencyRecoveryHome,
    RouteName.agencyAgedBalance: RouteName.agencyRecoveryHome,
    RouteName.agencyPropertiesHome: RouteName.agencyHome,
    RouteName.agencyLeasesHome: RouteName.agencyHome,
    RouteName.agencyVisitsHome: RouteName.agencyHome,
    RouteName.agencyListingsHome: RouteName.agencyHome,
    RouteName.agencyPropertyForm: RouteName.agencyPropertiesHome,
    RouteName.agencyUnit: RouteName.agencyPropertiesHome,
    RouteName.agencyUnitForm: RouteName.agencyPropertiesHome,
    RouteName.agencyPropertyType: RouteName.agencyPropertiesHome,
    RouteName.agencyPropertyWizard: RouteName.agencyPropertiesHome,
    RouteName.agencyPropertyGallery: RouteName.agencyPropertiesHome,
    RouteName.agencyPropertyUnits: RouteName.agencyPropertiesHome,
    RouteName.agencyUnitImages: RouteName.agencyPropertiesHome,
    RouteName.agencyListingActions: RouteName.agencyPropertiesHome,
    RouteName.agencyUnitsHome: RouteName.agencyHome,
    RouteName.agencyPlacesHome: RouteName.agencyHome,
    RouteName.agencyPlace: RouteName.agencyPlacesHome,
    RouteName.agencyPlaceForm: RouteName.agencyPlacesHome,
    RouteName.agencyPlaceMap: RouteName.agencyPlacesHome,
    RouteName.agencyPlaceManualAddress: RouteName.agencyPlacesHome,
    RouteName.agencyStockHome: RouteName.agencyHome,
    RouteName.agencyStockItem: RouteName.agencyStockHome,
    RouteName.agencyStockItemForm: RouteName.agencyStockHome,
    RouteName.agencyStockMovementForm: RouteName.agencyStockHome,
    RouteName.agencyLeaseForm: RouteName.agencyLeasesHome,
    RouteName.agencyLeaseAction: RouteName.agencyLeasesHome,
    RouteName.agencyLeaseUnitChoice: RouteName.agencyLeasesHome,
    RouteName.agencyLeaseTermination: RouteName.agencyLeasesHome,
    RouteName.agencyLeaseRenewal: RouteName.agencyLeasesHome,
    RouteName.agencyLeaseAttestation: RouteName.agencyLeasesHome,
    RouteName.agencyVisit: RouteName.agencyVisitsHome,
    RouteName.agencyVisitForm: RouteName.agencyVisitsHome,
    RouteName.agencyListingItem: RouteName.agencyListingsHome,
    RouteName.agencyListingForm: RouteName.agencyListingsHome,
    RouteName.agencyMaintenanceHome: RouteName.agencyHome,
    RouteName.agencyInterventionNew: RouteName.agencyInterventions,
    RouteName.agencyInterventionEdit: RouteName.agencyInterventions,
    RouteName.agencyInterventionQuoteForm: RouteName.agencyInterventions,
    RouteName.agencyInterventionQuoteCompare: RouteName.agencyInterventions,
    RouteName.agencyInterventionInvoiceForm: RouteName.agencyInterventions,
    RouteName.agencyEmergency: RouteName.agencyInterventions,
    RouteName.agencyTenantRequests: RouteName.agencyMaintenanceHome,
    RouteName.agencyQuotes: RouteName.agencyMaintenanceHome,
    RouteName.agencyQuoteSubmission: RouteName.agencyQuotes,
    RouteName.agencySuppliers: RouteName.agencyMaintenanceHome,
    RouteName.agencySupplier: RouteName.agencySuppliers,
    RouteName.agencySupplierForm: RouteName.agencySuppliers,
    RouteName.agencyPlanningHome: RouteName.agencyHome,
    RouteName.agencyPlanningEvent: RouteName.agencyPlanningHome,
    RouteName.agencyPlanningEventForm: RouteName.agencyPlanningHome,
    RouteName.agencyTasks: RouteName.agencyPlanningHome,
    RouteName.agencyTask: RouteName.agencyTasks,
    RouteName.agencyTaskForm: RouteName.agencyTasks,
    PlanningRoutes.team: RouteName.agencyPlanningHome,
    PlanningRoutes.service: PlanningRoutes.team,
    PlanningRoutes.assignment: PlanningRoutes.team,
    PlanningRoutes.unavailability: PlanningRoutes.team,
    ...housekeepingParents,
    ...inspectionsParents,
    ...incidentsParents,
    ...serviceRequestsParents,
    ...equipmentParents,
    ...maintenancePlansParents,
    ...maintenanceParents,
    ...contractsParents,
    ...moneyParents,
    RouteName.agencyDocumentsHome: RouteName.agencyHome,
    RouteName.agencyDocument: RouteName.agencyDocumentsHome,
    RouteName.agencyDocumentUpload: RouteName.agencyDocumentsHome,
    RouteName.agencyFolders: RouteName.agencyDocumentsHome,
    RouteName.agencyFolder: RouteName.agencyFolders,
    RouteName.agencyCompliance: RouteName.agencyDocumentsHome,
    RouteName.agencyCertificate: RouteName.agencyCompliance,
    RouteName.agencyCertificateNew: RouteName.agencyCompliance,
    RouteName.agencyInspections: RouteName.agencyHome,
    RouteName.agencyInspection: RouteName.agencyInspections,
    RouteName.agencyInspectionNew: RouteName.agencyInspections,
    RouteName.agencyMandatesHome: RouteName.agencyHome,
    RouteName.agencyMandate: RouteName.agencyMandatesHome,
    RouteName.agencyMandateNew: RouteName.agencyMandatesHome,
    RouteName.agencyMandants: RouteName.agencyMandatesHome,
    RouteName.agencyMandateTerms: RouteName.agencyMandatesHome,
    RouteName.agencyLeadsHome: RouteName.agencyHome,
    RouteName.agencyLead: RouteName.agencyLeadsHome,
    RouteName.agencyLeadNew: RouteName.agencyLeadsHome,
    RouteName.agencyReservationsHome: RouteName.agencyHome,
    RouteName.agencyReservation: RouteName.agencyReservationsHome,
    RouteName.agencyReservationNew: RouteName.agencyReservationsHome,
    RouteName.agencyReservationCalendar: RouteName.agencyReservationsHome,
    RouteName.agencyReportsHome: RouteName.agencyHome,
    RouteName.agencyReport: RouteName.agencyReportsHome,
    RouteName.agencyAnalytics: RouteName.agencyReportsHome,
    RouteName.agencyAttestations: RouteName.agencyReportsHome,
    RouteName.newConversation: RouteName.messages,
    RouteName.conversation: RouteName.messages,
    RouteName.support: RouteName.messages,
    RouteName.newSupportTicket: RouteName.messages,
    RouteName.supportTicket: RouteName.messages,
  };

  /// Écrans qui s'empilent sur un autre : chacun doit offrir un retour.
  @visibleForTesting
  static Iterable<String> get childRoutes => _parents.keys;

  static Route<Object?> generateRoute(RouteSettings settings) {
    final tab = AppTab.named(settings.name);
    if (tab != null) {
      final selected = ValueNotifier(tab);
      final space = AppSpace.of(tab);
      return ShellRoute(
        selected,
        space,
        AppShell(tab: selected, space: space, pageFor: _tabPage),
        settings: settings,
      );
    }
    final page =
        _page(settings.name, settings.arguments) ?? const RouteErrorScreen();
    return settings.name == RouteName.spaceChoice
        ? sheetRoute(page, settings)
        : slideInRoute(page, settings);
  }

  static List<Route<Object?>> initialRoutes(String location) => [
    for (final step in stackFor(_resolve(location) ?? _home))
      generateRoute(step.settings),
  ];

  /// La destination précédée de ses écrans parents, racine en tête.
  static List<AppLocation> stackFor(AppLocation target) {
    final stack = [target];
    var parent = _parents[target.name];
    while (parent != null) {
      stack.insert(0, AppLocation(parent));
      parent = _parents[parent];
    }
    return stack;
  }

  /// Revient à la destination si elle est déjà ouverte, sinon repart de sa
  /// hiérarchie. La racine déjà ouverte garde son état, onglets compris ;
  /// un onglet d'un autre espace remplace la coquille.
  static void go(NavigatorState navigator, String name, {Object? arguments}) {
    final stack = stackFor(AppLocation(name, arguments));
    final root = stack.first;
    final tab = AppTab.named(root.name);
    var rootKept = false;
    var alreadyOpen = false;
    navigator.popUntil((route) {
      if (route is ShellRoute) {
        if (tab == null || !route.space.all.contains(tab)) {
          return route.isFirst;
        }
        route.tab.value = tab;
        return rootKept = true;
      }
      final settings = route.settings;
      if (settings.name == name && settings.arguments == arguments) {
        return alreadyOpen = true;
      }
      if (settings.name == root.name) return rootKept = true;
      return route.isFirst;
    });
    if (alreadyOpen) return;
    if (!rootKept) {
      navigator
          .pushNamedAndRemoveUntil(
            root.name,
            (_) => false,
            arguments: root.arguments,
          )
          .ignore();
    }
    for (final step in stack.skip(1)) {
      navigator.pushNamed(step.name, arguments: step.arguments).ignore();
    }
  }

  /// Raccourci d'un tableau de bord ou d'un menu : le retour ramène ici, sans
  /// les écrans parents que [go] reconstituerait.
  static void open(NavigatorState navigator, String name) {
    if (AppTab.named(name) != null) return go(navigator, name);
    navigator.pushNamed(name).ignore();
  }

  /// Lien reçu application ouverte : la pile est repositionnée, pas empilée.
  static void openLink(NavigatorState navigator, Uri uri) {
    final target = DeepLinkGuard.resolve(uri) ?? _home;
    go(navigator, target.name, arguments: target.arguments);
  }

  static AppLocation? _resolve(String location) {
    final uri = Uri.tryParse(location);
    return uri == null ? null : DeepLinkGuard.resolve(uri);
  }

  static Widget? _page(String? name, Object? arguments) =>
      authPage(name, arguments) ??
      sebookPage(name, arguments) ??
      messagesPage(name, arguments) ??
      supportPage(name, arguments) ??
      tenantPage(name, arguments) ??
      ownerPage(name, arguments) ??
      notificationsPage(name) ??
      accountPage(name) ??
      leaseSignaturePage(name, arguments) ??
      invitationsPage(name, arguments) ??
      proApplicationPage(name, arguments) ??
      ownershipTransferPage(name, arguments) ??
      agencyOrganizationPage(name, arguments) ??
      agencyTeamPage(name, arguments) ??
      agencyAgenciesPage(name, arguments) ??
      agencySettingsPage(name, arguments) ??
      agencySubscriptionPage(name, arguments) ??
      agencyCampaignsPage(name, arguments) ??
      agencyPage(name, arguments) ??
      moneyPage(name, arguments);

  static Widget _tabPage(AppTab tab) => switch (tab) {
    AppTab.explore => exploreTab(),
    AppTab.listings => listingsTab(),
    AppTab.videos => videosTab(),
    AppTab.map => mapTab(),
    AppTab.stays => staysTab(),
    AppTab.messages => messagesTab(),
    AppTab.account => accountTab(),
    AppTab.tenantHome ||
    AppTab.tenantRent ||
    AppTab.tenantRequests ||
    AppTab.tenantDocuments => tenantPage(tab.route, null)!,
    AppTab.ownerHome ||
    AppTab.ownerProperties ||
    AppTab.ownerStatement ||
    AppTab.ownerPayouts ||
    AppTab.ownerDocuments ||
    AppTab.ownerTax => ownerPage(tab.route, null)!,
    AppTab.tenantMore || AppTab.ownerMore => const SizedBox.shrink(),
    AppTab.agencyHome ||
    AppTab.agencyUnpaid ||
    AppTab.agencyInterventions ||
    AppTab.agencyPortfolio ||
    AppTab.agencyMenu => agencyPage(tab.route, null)!,
  };
}

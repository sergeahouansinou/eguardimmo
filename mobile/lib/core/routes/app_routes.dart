abstract final class RouteName() {
  static const explore = '/explorer';
  static const stays = '/sejours';
  static const messages = '/messages';
  static const account = '/compte';
  static const login = '/connexion';
  static const listing = '/annonces/detail';

  static const tenantHome = '/profil/locataire';
  static const tenantLeases = '$tenantHome/biens';
  static const tenantLease = '$tenantLeases/detail';
  static const tenantRent = '$tenantHome/loyers';
  static const tenantInstallment = '$tenantRent/detail';
  static const tenantPayRent = '$tenantRent/payer';
  static const tenantRequests = '$tenantHome/demandes';
  static const tenantNewRequest = '$tenantRequests/nouvelle';
  static const tenantRequest = '$tenantRequests/detail';
  static const tenantDocuments = '$tenantHome/documents';

  static const ownerHome = '/profil/proprietaire';
  static const ownerPayouts = '$ownerHome/reversements';
  static const ownerStatement = '$ownerHome/releve';
  static const ownerProperties = '$ownerHome/biens';
  static const ownerDocuments = '$ownerHome/documents';

  static const agencyHome = '/profil/agence';
  static const agencyUnpaid = '$agencyHome/impayes';
  static const agencyInterventions = '$agencyHome/interventions';
  static const agencyIntervention = '$agencyInterventions/detail';
  static const agencyUnpaidItem = '$agencyUnpaid/creance';
  static const agencyPortfolio = '$agencyHome/portefeuille';
  static const agencyProperty = '$agencyPortfolio/bien';
  static const agencyLease = '$agencyPortfolio/bail';
  static const agencyMenu = '$agencyHome/menu';
  static const agencyAccount = '$agencyHome/compte';
  static const agencyMessages = '$agencyHome/messagerie';
  static const agencyOrganization = '$agencyHome/agence';
  static const agencyTeam = '$agencyOrganization/equipe';
  static const agencyMember = '$agencyTeam/membre';
  static const agencySubscription = '$agencyOrganization/abonnement';
  static const agencyActivity = '$agencyOrganization/journal';
  static const agencyCampaigns = '$agencyHome/campagnes';
  static const agencyCampaign = '$agencyCampaigns/detail';
  static const agencyNewCampaign = '$agencyCampaigns/nouvelle';

  static const notifications = '/notifications';
  static const accountProfile = '$account/profil';
  static const accountSecurity = '$account/securite';
  static const accountTwoFactor = '$accountSecurity/double-authentification';
  static const accountDevices = '$accountSecurity/appareils';
  static const accountNotificationPrefs = '$account/notifications';
  static const accountPrivacy = '$account/donnees';
  static const accountDisplay = '$account/affichage';
  static const accountHelp = '$account/aide';
  static const agencyTenantsHome = '$agencyHome/locataires';
  static const agencyTenant = '$agencyTenantsHome/fiche';
  static const agencyTenantNew = '$agencyTenantsHome/nouveau';
  static const agencyTenantEdit = '$agencyTenantsHome/modifier';
  static const agencyRecoveryHome = '$agencyHome/recouvrement';
  static const agencyRecoveryCase = '$agencyRecoveryHome/dossier';
  static const agencyRecoveryOpen = '$agencyRecoveryHome/ouvrir';
  static const agencyAgedBalance = '$agencyRecoveryHome/balance-agee';
  static const agencyPropertiesHome = '$agencyHome/biens';
  static const agencyPropertyForm = '$agencyPropertiesHome/formulaire';
  static const agencyUnit = '$agencyPropertiesHome/lot';
  static const agencyUnitForm = '$agencyUnit/formulaire';
  static const agencyLeasesHome = '$agencyHome/baux';
  static const agencyLeaseForm = '$agencyLeasesHome/formulaire';
  static const agencyLeaseAction = '$agencyLeasesHome/action';
  static const agencyVisitsHome = '$agencyHome/visites';
  static const agencyVisit = '$agencyVisitsHome/detail';
  static const agencyVisitForm = '$agencyVisitsHome/formulaire';
  static const agencyListingsHome = '$agencyHome/annonces';
  static const agencyListingItem = '$agencyListingsHome/detail';
  static const agencyListingForm = '$agencyListingsHome/formulaire';

  static const agencyMaintenanceHome = '$agencyHome/maintenance';
  static const agencyInterventionNew = '$agencyInterventions/nouvelle';
  static const agencyInterventionEdit = '$agencyInterventions/modifier';
  static const agencyInterventionQuoteForm = '$agencyInterventions/devis';
  static const agencyInterventionQuoteCompare =
      '$agencyInterventions/comparaison';
  static const agencyInterventionInvoiceForm = '$agencyInterventions/facture';
  static const agencyEmergency = '$agencyInterventions/urgence';
  static const agencyTenantRequests = '$agencyMaintenanceHome/demandes';
  static const agencyQuotes = '$agencyMaintenanceHome/devis';
  static const agencyQuoteSubmission = '$agencyQuotes/soumission';
  static const agencySuppliers = '$agencyMaintenanceHome/prestataires';
  static const agencySupplier = '$agencySuppliers/detail';
  static const agencySupplierForm = '$agencySuppliers/formulaire';
  static const agencyPlanningHome = '$agencyHome/planning';
  static const agencyPlanningEvent = '$agencyPlanningHome/evenement';
  static const agencyPlanningEventForm =
      '$agencyPlanningHome/evenement/formulaire';
  static const agencyTasks = '$agencyPlanningHome/taches';
  static const agencyTask = '$agencyTasks/detail';
  static const agencyTaskForm = '$agencyTasks/formulaire';
  static const agencyMoneyHome = '$agencyHome/argent';

  static const newConversation = '$messages/conversations/nouvelle';
  static const conversation = '$messages/conversations/detail';
  static const support = '$messages/support';
  static const newSupportTicket = '$support/nouvelle';
  static const supportTicket = '$support/detail';
}

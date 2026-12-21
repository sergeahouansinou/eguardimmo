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

  static const newConversation = '$messages/conversations/nouvelle';
  static const conversation = '$messages/conversations/detail';
  static const support = '$messages/support';
  static const newSupportTicket = '$support/nouvelle';
  static const supportTicket = '$support/detail';
}

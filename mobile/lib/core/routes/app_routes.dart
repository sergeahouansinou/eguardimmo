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

  static const agencyDocumentsHome = '$agencyHome/documents';
  static const agencyDocument = '$agencyDocumentsHome/detail';
  static const agencyDocumentUpload = '$agencyDocumentsHome/deposer';
  static const agencyFolders = '$agencyDocumentsHome/dossiers';
  static const agencyFolder = '$agencyFolders/detail';
  static const agencyCompliance = '$agencyDocumentsHome/conformite';
  static const agencyCertificate = '$agencyCompliance/detail';
  static const agencyCertificateNew = '$agencyCompliance/nouvelle';
  static const agencyInspections = '$agencyHome/etats-des-lieux';
  static const agencyInspection = '$agencyInspections/detail';
  static const agencyInspectionNew = '$agencyInspections/nouveau';
  static const agencyMandatesHome = '$agencyHome/mandats';
  static const agencyMandate = '$agencyMandatesHome/detail';
  static const agencyMandateNew = '$agencyMandatesHome/nouveau';
  static const agencyMandants = '$agencyMandatesHome/mandants';
  static const agencyMandateTerms = '$agencyMandatesHome/honoraires';
  static const agencyReportsHome = '$agencyHome/rapports';
  static const agencyReport = '$agencyReportsHome/detail';
  static const agencyAnalytics = '$agencyReportsHome/analytique';
  static const agencyAttestations = '$agencyReportsHome/attestations';

  static const newConversation = '$messages/conversations/nouvelle';
  static const conversation = '$messages/conversations/detail';
  static const support = '$messages/support';
  static const newSupportTicket = '$support/nouvelle';
  static const supportTicket = '$support/detail';
}

"use client";

import {
  AvisEcheanceLoyerPage,
  BankingAccountsPage,
  BankingImportPage,
  BankingPointagePage,
  BankingReconciliationDetailPage,
  BankingReconciliationsPage,
  BankingStatementDetailPage,
  BankingStatementsPage,
  BailEcheancierPage,
  BailFormPage,
  BailSortiePage,
  CandidatDossierPage,
  CandidatInvitePage,
  CandidatsPage,
  ChargesExerciseDetailPage,
  ChargesExerciseFormPage,
  ChargesAgencyExercisesPage,
  ChargesExpenseDetailPage,
  ChargesExpenseFormPage,
  ChargesAgencyExpensesPage,
  ChargesKeysPage,
  ChargesStatementPage,
  AgencyCertificatePage,
  AgencyCertificatesPage,
  DossierRecouvrementPage,
  DocumentsConformitePage,
  DossiersRecouvrementPage,
  EcheanceLoyerDetailPage,
  AgencyInvitePage,
  AgencyTeamPage,
  EquipeRolesPage,
  EtatLieuxComparePage,
  EtatLieuxFormPage,
  FacturationFactureDetailPage,
  MaintenanceQuotesPage,
  MaintenanceSuppliersPage,
  OwnerFundsBatchPage,
  OwnerFundsClosingPage,
  OwnerFundsFeesPage,
  OwnerFundsMandantPage,
  OwnerFundsPayoutsPage,
  OwnerFundsSimulationPage,
  OwnerFundsRequestsPage,
  OwnerFundsTrustPage,
  ReportingAgencyHomePage,
  ReportingGeneratePage,
  ReportingReportPage,
  ReportingReportsPage,
  ReportingStatementPage,
  FacturationFactureFormPage,
  BalanceAgeePage,
  AgencyDebtsPage,
  AgencyInterventionDetailPage,
  AgencyInterventionFormPage,
  AgencyInterventionsPage,
  AgencyTaskDetailPage,
  AgencyTaskFormPage,
  AgencyTasksPage,
  AgencyDebtSheetRoute,
  AgencyLocataireDetailPage,
  AgencyLocatairesPage,
  InvitationLocatairePage,
  LocataireFormPage,
  PaiementsLoyerPage,
  QuittanceLoyerDetailPage,
  QuittancesLoyerPage,
  ReservationContratPage,
  ReservationFormPage,
  ReservationsPage,
  TenantInspectionDetailPage,
  TenantInspectionFormPage,
  TenantInsurancePage,
  TenantNoticeDetailPage,
  TenantRequestsDigest,
  AgencyJournalPage,
  AgencyAnalyticsPage,
  OccupancyPage,
  RevenueExpensesPage,
  TaxDetailPage,
  TaxPage,
  DirectoryContactDetailPage,
  DirectoryContactFormPage,
  DirectoryAgencyContactsPage,
  PlanningEventDetailPage,
  PlanningEventFormPage,
  TimezoneSettingsPage,
} from "@eguardimmo/gestion";
import { BailDetailApiPage } from "@/features/location/baux/BailDetailApiPage";
import { BailFormApiPage } from "@/features/location/baux/BailFormApiPage";
import { BauxApiPage } from "@/features/location/baux/BauxApiPage";
import { CongesApiPage } from "@/features/location/conges/CongesApiPage";
import { AgencyAgendaScreen } from "@/features/agenda/AgencyAgendaScreen";
import { EdlApiPage } from "@/features/location/edl/EdlApiPage";
import { AgencyIdentityPage } from "./AgencyIdentityPage";
import { bindLot, bindScreen } from "./bind";

export const LocatairesScreen = bindLot(AgencyLocatairesPage);
export const LocataireDetailScreen = bindLot(AgencyLocataireDetailPage);
export const LocataireFormScreen = bindLot(LocataireFormPage);
export const CandidatsScreen = bindLot(CandidatsPage);
export const CandidatInviteScreen = bindLot(CandidatInvitePage);
export const CandidatDossierScreen = bindLot(CandidatDossierPage);

export const IdentiteLegaleScreen = bindLot(AgencyIdentityPage);
export const AvisEcheanceScreen = bindLot(AvisEcheanceLoyerPage);
export const InvitationLocataireScreen = bindLot(InvitationLocatairePage);

export const BauxScreen = bindLot(BauxApiPage);
export const BailDetailScreen = bindLot(BailDetailApiPage);
export const BailFormScreen = bindLot(BailFormPage);
export const BailFormApiScreen = bindLot(BailFormApiPage);
export const BailEcheancierScreen = bindLot(BailEcheancierPage);
export const BailSortieScreen = bindLot(BailSortiePage);
export const EtatsLieuxScreen = bindLot(EdlApiPage);
export const EtatLieuxScreen = bindLot(TenantInspectionDetailPage);
export const EtatLieuxCompareScreen = bindLot(EtatLieuxComparePage);
export const EtatLieuxFormScreen = bindLot(TenantInspectionFormPage);
export const EtatLieuxModifierScreen = bindLot(EtatLieuxFormPage);
export const CongesScreen = bindLot(CongesApiPage);
export const CongeDetailScreen = bindLot(TenantNoticeDetailPage);
export const AssurancesScreen = bindLot(TenantInsurancePage);
export const DemandesLocatairesScreen = bindLot(TenantRequestsDigest);
export const ReservationsScreen = bindLot(ReservationsPage);
export const ReservationFormScreen = bindLot(ReservationFormPage);
export const ReservationContratScreen = bindLot(ReservationContratPage);

export const EquipeScreen = bindScreen(AgencyTeamPage);
export const EquipeInviteScreen = bindScreen(AgencyInvitePage);
export const EquipeRolesScreen = bindScreen(EquipeRolesPage);

export const LoyerDetailScreen = bindLot(EcheanceLoyerDetailPage);
export const LoyersPaiementsScreen = bindLot(PaiementsLoyerPage);
export const LoyersQuittancesScreen = bindLot(QuittancesLoyerPage);
export const LoyerQuittanceDetailScreen = bindLot(QuittanceLoyerDetailPage);

export const ImpayesRecouvrementScreen = bindLot(AgencyDebtsPage);
export const ImpayeScreen = bindLot(({ id }: { id: string }) => <AgencyDebtSheetRoute id={id} fallback={<EcheanceLoyerDetailPage id={id} />} />);
export const BalanceAgeeScreen = bindLot(BalanceAgeePage);
export const DossiersRecouvrementScreen = bindLot(DossiersRecouvrementPage);
export const DossierRecouvrementScreen = bindLot(DossierRecouvrementPage);

export const FactureFormScreen = bindLot(FacturationFactureFormPage);
export const FactureDetailScreen = bindLot(FacturationFactureDetailPage);

export const ConformiteApiScreen = bindLot(AgencyCertificatesPage);
export const PieceConformiteApiScreen = bindLot(AgencyCertificatePage);
export const DocumentsConformiteScreen = bindLot(DocumentsConformitePage);

export const InterventionsApiScreen = bindLot(AgencyInterventionsPage);
export const InterventionFormApiScreen = bindLot(AgencyInterventionFormPage);
export const InterventionDetailApiScreen = bindLot(AgencyInterventionDetailPage);
export const PrestatairesApiScreen = bindLot(MaintenanceSuppliersPage);
export const DevisApiScreen = bindLot(MaintenanceQuotesPage);

export const ReversementsApiScreen = bindLot(OwnerFundsPayoutsPage);
export const ReversementLotApiScreen = bindLot(OwnerFundsBatchPage);
export const ReversementMandantApiScreen = bindLot(OwnerFundsMandantPage);
export const DemandesIbanApiScreen = bindLot(OwnerFundsRequestsPage);
export const HonorairesApiScreen = bindLot(OwnerFundsFeesPage);
export const BaremeApiScreen = bindLot(OwnerFundsSimulationPage);
export const FondsTiersApiScreen = bindLot(OwnerFundsTrustPage);
export const ClotureApiScreen = bindLot(OwnerFundsClosingPage);

export const DepensesScreen = bindLot(ChargesAgencyExpensesPage);
export const DepenseFormScreen = bindLot(ChargesExpenseFormPage);
export const DepenseDetailScreen = bindLot(ChargesExpenseDetailPage);
export const ChargesExercicesScreen = bindLot(ChargesAgencyExercisesPage);
export const ChargesExerciceFormScreen = bindLot(ChargesExerciseFormPage);
export const ChargesExerciceDetailScreen = bindLot(ChargesExerciseDetailPage);
export const ChargesDecompteScreen = bindLot(ChargesStatementPage);
export const ChargesClesScreen = bindLot(ChargesKeysPage);

export const BanquePointageScreen = bindLot(BankingPointagePage);
export const BanqueComptesScreen = bindLot(BankingAccountsPage);
export const BanqueRelevesScreen = bindLot(BankingStatementsPage);
export const BanqueReleveDetailScreen = bindLot(BankingStatementDetailPage);
export const BanqueImportScreen = bindLot(BankingImportPage);
export const BanqueEtatsScreen = bindLot(BankingReconciliationsPage);
export const BanqueEtatDetailScreen = bindLot(BankingReconciliationDetailPage);

export const AccueilApiScreen = bindLot(ReportingAgencyHomePage);
export const ComptesRendusApiScreen = bindLot(ReportingReportsPage);
export const CompteRenduGenerationApiScreen = bindLot(ReportingGeneratePage);
export const CompteRenduApiScreen = bindLot(ReportingReportPage);
export const ReleveMandantApiScreen = bindLot(ReportingStatementPage);

export const AgendaScreen = bindLot(AgencyAgendaScreen);
export const EvenementFormScreen = bindLot(PlanningEventFormPage);
export const EvenementDetailScreen = bindLot(PlanningEventDetailPage);
export const TachesScreen = bindLot(AgencyTasksPage);
export const TacheFormScreen = bindLot(AgencyTaskFormPage);
export const TacheDetailScreen = bindLot(AgencyTaskDetailPage);
export const ContactsScreen = bindLot(DirectoryAgencyContactsPage);
export const ContactFormScreen = bindLot(DirectoryContactFormPage);
export const ContactDetailScreen = bindLot(DirectoryContactDetailPage);
export const JournalScreen = bindLot(AgencyJournalPage);
export const FuseauHoraireScreen = bindLot(TimezoneSettingsPage);

export const AnalytiqueScreen = bindLot(AgencyAnalyticsPage);
export const AnalytiqueRevenusScreen = bindLot(RevenueExpensesPage);
export const AnalytiqueOccupationScreen = bindLot(OccupancyPage);
export const FiscaliteScreen = bindLot(TaxPage);
export const FiscaliteDetailScreen = bindLot(TaxDetailPage);

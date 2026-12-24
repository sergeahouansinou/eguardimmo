# ADR 0005 — Découpage des modules métier

Statut : accepté (2026-11-13). Complète l'ADR 0001. Cloisonnement : ADR 0006. Flux financiers : ADR 0007.
Amendements acceptés (2026-11-15) : module Catalog et clé étrangère vers ses référentiels (ADR 0018), module Parties et ses dépendances (ADR 0019).
Amendements acceptés (2026-11-15) : Messaging → Identity (annuaire des opérateurs) et Messaging → Organizations (appartenance, équipe) ; Recovery → Accounting, Documents, Parties, Leases et Recovery ⇢ RecoveryBundleSent ⇢ Notifications (ADR 0023). Amendement accepté (2026-11-16) : Leases → Organizations (`MembershipDirectory`, rôle du membre courant) pour masquer la note du bail et les garanties au rôle comptable, refus par défaut si l'adhésion est introuvable. Amendement accepté (2026-11-16) : Mandates → Organizations (`MembershipDirectory` : organisation d'agence seulement, rôle du membre courant) et Mandates → Documents (existence de la pièce signée), lecture seule (ADR 0025). Les demandes d'assistance (support) sont des données de plateforme, hors organisation, rattachées au besoin à l'organisation du demandeur.
Amendement accepté (2026-11-16, ADR 0026) : Rent → Leases, Documents, Parties, Properties, Organizations (`MembershipDirectory`, nom de l'émetteur), Catalog (sens de composante), Leases ⇢ BailSigné (`LeaseSigned`) ⇢ Rent, Rent ⇢ AvisImpayé (`InstallmentOverdue`) ⇢ Recovery.
Amendement accepté (2026-11-16, ADR 0024) : Parties → Identity (`TenantInvitations`, `ProfileRegistry`), Parties → Organizations (`OrganizationDirectory`, nom de l'organisation), Leases → Parties (`PartyLinks`) et Leases → Organizations (`OrganizationDirectory`) pour l'espace locataire. Identity ne dépend d'aucun module.
Amendement accepté (2026-11-17, ADR 0023) : Recovery → Rent (`RentLedger` : impayés, avis émis, solde du bail ; lecture seule) et Recovery → Organizations (`OrganizationDirectory`, nom de l'émetteur des pièces). Tant que le module Notifications n'existe pas, `RecoveryBundleSent` est écouté dans Recovery.
Amendement accepté (2026-11-18, ADR 0027) : Notifications → Identity (`User`, authentification), Organizations (`MembershipDirectory`, `OrganizationDirectory`), Leases (`LeaseDirectory`, `LeaseParticipants`) et Parties (`PartyLinks`), lecture seule ; Rent, Recovery, Leases, Documents ⇢ événements ⇢ Notifications ; Identity ⇢ `AccountDeleted` ⇢ Notifications. `SendBundleLink` reste dans Recovery (destinataire sans compte), Notifications écoute aussi `RecoveryBundleSent` pour l'avis de l'équipe.
Amendement accepté (2026-11-18, ADR 0028) : Invoicing → Organizations (`MembershipDirectory`, `OrganizationDirectory::legalIdentity`), Leases (`LeaseDirectory`, `LeaseParticipants`), Mandates (`MandateDirectory`), Parties (`PartyDirectory::invoiceIdentity`), Catalog (`TermDirectory`), Accounting, Documents, lecture seule sauf les écritures du grand livre ; Recovery → Invoicing (`InvoiceLedger`, lecture seule) ; Invoicing ⇢ `InvoiceOverdue` ⇢ Notifications.
Amendement accepté (2026-11-18, ADR 0029) : Maintenance → Parties (`PartyDirectory`), Properties (`UnitDirectory`), Leases (`LeaseDirectory`, `LeaseParticipants`), Mandates (`MandateDirectory`), Organizations (`MembershipDirectory`, `OrganizationDirectory`), Catalog (`TermDirectory`), Documents (`DocumentStore`, `Certificates`) et Accounting (`Ledger`, `LedgerReader`, écritures dans la transaction de l'appelant) ; Maintenance ⇢ huit événements ⇢ Notifications. Aucun module n'appelle Maintenance.
Amendement accepté (2026-11-18, ADR 0031) : module OwnerFunds (famille Gestion : honoraires de gestion, reversements, contrôle des fonds de tiers) → Accounting (`Ledger`, `LedgerReader`, `LedgerAggregates`), Mandates (`MandateDirectory`), Parties (`PartyDirectory::payoutAccount`), Invoicing (`ManagementFeeInvoices`), Organizations (`MembershipDirectory`, `OrganizationDirectory`) et Rent (`OwnerBackfill` : rattrapage et réconciliation, lecture et écritures du grand livre dans la transaction de l'appelant) ; Rent → Mandates (`MandateDirectory`, lecture seule) et Accounting (`LedgerAggregates`) ; Maintenance → Accounting inchangé ; OwnerFunds ⇢ `PayoutExecuted`, `PayoutFailed`, `PayoutReturned`, `TrustFundsGapDetected` ⇢ Notifications. Aucun module n'appelle OwnerFunds, Invoicing n'appelle pas OwnerFunds (pas de cycle) ; Reporting lit le grand livre (ADR 0030). Le lien OwnerFunds → Catalog prévu à l'origine n'a pas été nécessaire.
Amendement accepté (2026-11-19, ADR 0030) : Reporting → Accounting (`LedgerAggregates` : `movements`, `partyStatement`, `outstandingAging`, `dueByLeases`, `ownerFunds`, `closedThrough`, `version`), Mandates (`MandateDirectory::coverageDuring`), Parties (`PartyDirectory`), Properties (`UnitDirectory`), Leases (`LeaseDirectory`, `LeaseParticipants::tenantsAtMany`), Organizations (`MembershipDirectory`, `OrganizationDirectory`), Documents (`IssuedDocuments`, `DocumentStore`) ; lecture SQL des faits (comptes, dates, statuts, références ; jamais un montant, jamais `journal_*` ni `accounts`) par `Reporting\Support\Reading` ; écriture limitée à ses propres tables (`management_reports`, `management_report_lines`, `management_report_sequences`, `reporting_mandant_locks`) ; Reporting ⇢ `ManagementReportPublished`, `ReportsDue` ⇢ Notifications (`ReportsDue` seul est écouté au lot 2). Aucun module n'appelle Reporting.
Amendement accepté (2026-11-19, ADR 0032, lot 1) : Parties → Identity (`OwnerInvitations`, `ProfileRegistry`) ; Mandates → Parties (`OwnerLinks`) et Identity (enum `OwnerAccessRole`) pour `MandateDirectory::visibleToOwner` ; Parties n'appelle ni Mandates ni Properties ; Identity ne dépend d'aucun module. Prévus avec leurs lots, non encore créés : Leases, Invoicing, Maintenance, Reporting, OwnerFunds, Notifications, Messaging → Mandates (`visibleToOwner`) ; OwnerFunds → Parties (`PartyBankAccounts`, écriture) et Documents (`DocumentStore`) ; Maintenance ⇢ `ApprovalRequested` ; Parties ⇢ `OwnerAccessRevoked` (créé avec son consommateur) ; OwnerFunds ⇢ trois événements de compte de paiement ; `/owner/properties` et `/owner/documents` hébergés par Mandates.
Amendement accepté (2026-11-19, ADR 0032, lot 2) : Leases, Invoicing, Maintenance, Reporting → Mandates (`MandateDirectory::ownerScope`, qui rend un `OwnerScopeData` : couples (organisation, mandant) de `visibleToOwner` et lots couverts avec leurs dates), lecture seule ; Mandates → Documents (`DocumentStore::findMany`, pièces partagées) ; Maintenance → Documents (`DocumentStore::findMany`, `stream`, fichiers partagés) ; Reporting → Leases (`LeaseDirectory::occupancyAt`, retard par lot), Properties (`UnitDirectory`), Organizations (`OrganizationDirectory`), Documents (`DocumentStore::stream`) et Identity (enum `OwnerAccessRole`) ; Reporting lit en SQL `payout_items` et `payout_batches` (OwnerFunds) pour `/owner/payouts`, faits seulement (numéro, date, statut, quatre derniers caractères, montant déjà arrêté par OwnerFunds), jamais `journal_*`. Aucun lien nouveau dans le sens inverse : pas de cycle. `/owner/mandates` est hébergé par Mandates, `/owner/leases` par Leases, `/owner/invoices` par Invoicing, `/owner/interventions` par Maintenance, `/owner/management-reports`, `/owner/rent/{month}` et `/owner/payouts` par Reporting.
Amendement accepté (2026-11-19, ADR 0032, lot 3) : Notifications → Mandates (`MandateDirectory::visibleToOwner`, lecture des notifications `owner`) et Parties (`OwnerLinks::accountsOfMandant`, destinataires d'un mandant) ; OwnerFunds → Parties (`PartyBankAccounts`, écriture du compte en attente, activation, rejet), Documents (`DocumentStore`, pièce du RIB), Mandates (`MandateDirectory::ownerScope`, `assertOwnerWritable`) et Identity (enum `OwnerAccessRole`, `User`) ; Maintenance → Identity (`TwoFactorProofs`, preuve 2FA de la décision) ; Parties ⇢ `OwnerAccessRevoked` ⇢ OwnerFunds (abandon de la demande de changement de compte) ; Mandates ⇢ `MandateEndRequested`, Maintenance ⇢ `ApprovalRequested`, Reporting ⇢ `ManagementReportPublished`, OwnerFunds ⇢ `PayoutAccountChangeRequested`, `PayoutAccountChangeConfirmed`, `PayoutAccountChangeApproved`, `PayoutAccountChangeContested` ⇢ Notifications. OwnerFunds n'utilise pas `OwnerLinks`. Aucun cycle : Parties, Mandates et Identity n'appellent ni OwnerFunds, ni Notifications, ni Maintenance.
Amendement accepté (2026-11-19, ADR 0033, lot 1) : Messaging → Leases (`LeaseDirectory::visibleToTenant`, `findMany`), Parties (`PartyLinks`, `OwnerLinks`, `PartyDirectory`), Mandates (`MandateDirectory::visibleToOwner`, `findMany`), Accounting (`LedgerAggregates::ownerFunds`, grâce du mandant), Organizations (`OrganizationDirectory::names`, `MembershipDirectory`), Documents (`DocumentStore`, dont `purgeEarly`) et Identity (`TwoFactorProofs`, enum `OwnerAccessRole`), lecture seule ; Messaging ⇢ `ConversationMessagePosted` consommé par Notifications ; Parties ⇢ `PartyAnonymized` consommé par Messaging. Messaging n'importe aucun autre dossier de ces modules. Revue de sécurité du lot 1 : Messaging ⇢ `ConversationMessageRedacted` consommé par Notifications ; Notifications → Leases (`LeaseDirectory::visibleToTenant`) et Mandates (`MandateDirectory::visibleToOwner`), lecture seule.
Amendement accepté (2026-11-19, ADR 0033, lot 3) : Messaging → Identity (`ProfileRegistry::has`, contrôle du profil `tenant` et `owner` à l'ouverture d'une demande) et Organizations (`MembershipDirectory::activeMembership`, `activeTeam`, lecture seule ; les lectures `team` et `settings` de la console sont hébergées par Messaging sous `support-access:*`, sans lien Organizations → Messaging) ; Messaging ⇢ `SupportTicketReplied`, `SupportAccessRequested`, `SupportAccessUsed`, `SupportAccessEmergencyOpened` consommés par Notifications ; Identity ⇢ `AccountDeleted` ⇢ Messaging (`ResolveTicketsOnAccountDeletion`) ; alias de middleware `support-access` déclaré par `MessagingServiceProvider`. Aucun cycle : Notifications ne lit pas Messaging.
Amendement accepté (2026-11-19, ADR 0033, lots 5 et 6) : Notifications → Leases (`LeaseDirectory`, `LeaseSchedule`, `LeaseParticipants::tenantsAtMany`), Properties (`UnitDirectory`, immeubles d'une audience), Mandates (`MandateDirectory::activeMandants`), Parties (`PartyDirectory`, `PartyLinks`, `OwnerLinks::accountsOfMandants`, comptes d'un lot de mandants) et Documents (`DocumentStore`, `StoredFileData`, enum `ScanStatus` : pièces de diffusion, envoi bloqué tant qu'une pièce n'est pas `clean`), lecture seule sauf le dépôt et la purge anticipée des pièces de diffusion ; Documents → aucun module (analyse antivirale `MalwareScanner`, tâche `documents:rescan-unverifiable`) ; Messaging → Leases (`LeaseDirectory::find`, fin du bail) et Mandates (`MandateDirectory::findMany`, fin du mandat) pour `messaging:purge`, liens déjà ouverts. Aucun cycle : Documents n'appelle ni Notifications ni Messaging.
Amendement accepté (2026-11-19, ADR 0033, lots 5 et 6, revue de sécurité) : Messaging → Documents (`PublicApi\AttachmentScanner`, enums `ScanStatus`, `ScanVerdict` et `ErrorCode` : analyse paresseuse des pièces à `path`, réponses 409 et 410 du module Documents) ; Notifications → Organizations (`MembershipDirectory::activeMembership`) et Identity (`User::hasConfirmedTwoFactor`) déjà ouverts pour la revérification de l'expéditeur. Aucun cycle : Documents n'appelle toujours aucun module.
Amendement accepté (2026-11-19, ADR 0034) : nouveau module Charges (famille Gestion : dépenses du bailleur, clés de répartition, régularisation des charges locatives) ; Charges → Accounting (`Ledger`, `LedgerReader`, `LedgerAggregates`), Rent (`ChargeProvisions`, `RentAdjustments`), Leases (`LeaseDirectory`, `LeaseParticipants`, `LeaseSchedule`), Properties (`UnitDirectory`), Mandates (`MandateDirectory`), Parties (`PartyDirectory`), Organizations (`MembershipDirectory`, `OrganizationDirectory`), Catalog (`TermDirectory`), Documents (`DocumentStore`, `IssuedDocuments`), Identity (`TwoFactorProofs`) et Maintenance (`SupplierInvoiceDirectory`, lecture seule) ; Charges ⇢ `ChargeStatementIssued`, `ChargeRegularizationDue` ⇢ Notifications ; Reporting → Charges (`DeclaredExpenses`) et lecture SQL des faits de `expenses` ; Accounting reste le grand livre, sans dépense ni régularisation ; Maintenance est appelée par Charges. Aucun cycle : aucun de ces modules n'appelle Charges.
Amendement accepté (2026-11-19, ADR 0035) : nouveau module Banking (famille Gestion : comptes bancaires suivis de l'organisation, relevés CSV et camt.053, pointage, états de rapprochement ; ne détient pas les fonds, n'initie aucun paiement) ; Banking → Accounting (`BankBook`, `Ledger`, `LedgerReader`, `LedgerAggregates`), Rent (`RentCollections`, `RentLedger`), Invoicing (`InvoiceSettlements`, `InvoiceLedger`), Parties (`PartyDirectory`, `PartyBankAccounts`), Documents (`DocumentStore`), Organizations (`MembershipDirectory`, `OrganizationDirectory`) et Identity (modèle `User`, preuve 2FA par les middlewares `two-factor` et `reauthenticated:two-factor`) ; OwnerFunds → Banking (`BankReconciliationStatus`) ; « rapprochement » retiré de la ligne du module Payments (réservé aux PSP). Le motif de clôture Banking est lu par `OwnerFunds\Actions\CloseAccountingMonth`.
Amendement accepté (2026-11-20, ADR 0036) : Inspections → Leases (`LeaseDirectory::tenantStanding`, `visibleToTenant`, `find`, `findMany`), Parties (`PartyLinks`), Documents (`DocumentStore`) et Organizations (`MembershipDirectory`) ; Payments → Leases (`tenantStanding`), Rent (`RentLedger::payableInstallments`, `isRecorded`) et Organizations (`MembershipDirectory`) ; Leases → Documents (`Certificates::record`, `IssuedDocuments`) ; Inspections, Payments, Leases, Parties ⇢ nouveaux événements ⇢ Notifications ; Payments ⇢ `PaymentConfirmed` ⇢ Rent ; Parties ⇢ `PartyAnonymized` ⇢ Inspections, Leases ; Documents ⇢ `CertificateDeadlineReached` (sujet `lease`) ⇢ Notifications. Aucun module n'appelle Inspections ni Payments. Aucun cycle.
Amendement proposé (2026-12-07, ADR 0043) : Payments → Organizations (`OrganizationDirectory`, pays du siège pour ouvrir le compte connecté et choisir le barème de commission). Aucun cycle.
Amendement accepté (2026-12-12) : Recovery → Mandates (`MandateDirectory::coveringUnits`) et Properties (`UnitDirectory::findMany`), lecture seule, pour la balance âgée regroupée par mandant et par immeuble.
Amendement accepté (2026-12-12) : Subscriptions lit en SQL, en lecture seule et sous l'`organization_id` de l'organisation courante, les faits de consommation de ses quotas : `units` et `leases` non archivés, `inspections`, locataires distincts (`lease_parties` joint à `leases`), somme de `stored_files.size_bytes`, `organization_members` non supprimés. Les cinq modules propriétaires appelant déjà `Entitlements`, une `PublicApi` en retour formerait un cycle. Toute la lecture tient dans `Subscriptions\Queries\UsageReading` (`DB::table`, aucun import de modèle ni de classe d'un autre module) et alimente `GET /org/{organization}/subscription/usage` ; Subscriptions n'écrit jamais hors de ses tables. Chaque compteur reprend le filtre de la fermeture passée à `assertWithin` : un changement de l'un impose celui de l'autre (`SubscriptionUsageTest`).

## Contexte

L'ancienne API compte 55 contextes dans `api/app/Immo`. Une première proposition les regroupait en 13 modules. La revue a relevé des modules fourre-tout (Leases, Billing, Marketplace), un abonnement placé à deux endroits et des capacités sans propriétaire (preuve documentaire, invitations, lectures transverses).

Règle de découpe : on sépare quand le **cycle de vie** ou l'**obligation légale** diffère, pas pour multiplier les modules.

## Décision

25 modules (dont Charges, amendement du 2026-11-19), plus `app/Shared` (technique, sans métier).

| Famille | Module | Responsabilité | Reprend de l'ancienne API |
|---|---|---|---|
| Socle | Identity | comptes, connexion, 2FA, profils, opérateurs | Users, Roles, Privileges |
| Socle | Organizations | agences et bailleurs autonomes, membres, rôles, invitations, carte professionnelle et garantie financière | Agencies, AgencyUsers, Collaborators |
| Socle | Catalog | référentiels et surcharges par organisation, définitions de champs personnalisés, étiquettes (ADR 0018) | nouveau |
| Socle | Parties | personnes et sociétés connues d'une organisation (locataires, mandants, garants, prestataires, signataires), coordonnées, identifiants, comptes bancaires, effacement RGPD (ADR 0019) | Tenants, Principals, Guarantors, Suppliers, Candidates |
| Socle | Geography | pays, départements, communes, adresses | Countries, Departments, Cities, Communes, Addresses |
| Socle | Documents | stockage probant, parcours de signature et journal de preuve (ADR 0011), scellement PAdES, horodatage qualifié, chaîne de hash | Signatures, Seals |
| Gestion | Properties | biens, unités, inventaire, médias | Properties, Inventory, Videos |
| Gestion | Mandates | mandats de gestion propriétaire ↔ organisation, registre des mandats | Mandates |
| Gestion | Leases | baux, parties au bail, renouvellements | Leases, Tenants, Contracts, UserAnnounce |
| Gestion | Inspections | états des lieux d'entrée et de sortie | Inspections |
| Gestion | Rent | échéancier, avis d'échéance, quittances | Receipts |
| Gestion | Payments | encaissements via PSP (Stripe, prélèvement SEPA), webhooks, rapprochement ; ne détient jamais les fonds | Payments |
| Gestion | Invoicing | factures d'honoraires, avoirs, facture électronique et e-reporting via plateforme agréée (ADR 0011) | Invoices, CreditNotes |
| Gestion | Recovery | impayés, relances, frais de recouvrement | Recovery |
| Gestion | Accounting | grand livre (source de vérité des soldes), périodes | Finance |
| Gestion | Charges | dépenses du bailleur, clés de répartition, régularisation des charges locatives (ADR 0034) | Expenses, ChargeRegularization |
| Gestion | Tax | fiscalité du bailleur par juridiction (France d'abord), conformité | Fiscality, Compliance |
| Gestion | Maintenance | interventions, prestataires, demandes | Maintenance, ServiceRequests, Suppliers |
| Gestion | OwnerFunds | honoraires de gestion, reversements aux mandants, contrôle des fonds de tiers | FeeStatements, PayoutBatches, PayoutHolds, TrustTransfers |
| Marché | Listings | annonces publiques de SeBook, favoris, prospects | Marketplace, Favorites, Leads, Adcards, UserRequests |
| Marché | Bookings | réservations courte durée sur SeBook, disponibilités, avis | Reservations, Reviews |
| Plateforme | Messaging | conversations temps réel | Messaging |
| Plateforme | Notifications | centre in-app, e-mail, push, préférences (ADR 0027) ; campagnes à venir | Notifications, Campaigns |
| Plateforme | Subscriptions | abonnement SaaS des organisations | Billing (si SaaS, à vérifier) |
| Plateforme | Reporting | tableaux de bord et exports, lecture seule | Reports, Analytics |

### Hors modules
- **Telemetry** : pas de module. Les erreurs vont dans un outil externe (choix ouvert : GlitchTip auto-hébergé ou Sentry).
- **À classer** après lecture de l'ancien code : Base, States, Tools, Workbench, Housekeeping, Shifts.

### Dépendances autorisées
Notation : `A → B` = A appelle la PublicApi de B ; `A ⇢ évt ⇢ B` = B écoute un événement de A.

- Organizations → Identity ; Subscriptions → Organizations
- Tout module → Catalog (référentiels, validation des champs personnalisés, étiquettes) ; Catalog n'appelle aucun autre module
- Properties, Mandates, Leases, Maintenance, Payments, Invoicing, Recovery, Accounting, Documents → Parties (ADR 0019) ; Parties → Catalog seulement
- Identity ⇢ AccountDeleted ⇢ Parties
- Parties → Identity (`TenantInvitations`, `ProfileRegistry`), Organizations (`OrganizationDirectory`) ; Leases → Parties (`PartyLinks`), Organizations (`OrganizationDirectory`) : espace locataire (ADR 0024)
- Properties → Geography ; Mandates → Properties, Organizations (agence, rôle du membre), Documents (pièce signée) ; Leases → Properties, Mandates, Organizations (rôle du membre, lecture seule)
- Rent, Invoicing → Accounting (même transaction, ADR 0007)
- Rent → Leases (`LeaseSchedule`, `LeaseDirectory`, `LeaseParticipants`), Parties (`PartyDirectory`), Properties (`UnitDirectory`), Organizations (`MembershipDirectory`), Catalog : lecture seule (ADR 0026)
- Tax → Accounting ; Bookings → Listings
- Leases, Inspections, Rent, Invoicing → Documents
- Leases ⇢ BailSigné ⇢ Rent (`LeaseSigned`)
- Payments ⇢ PaiementConfirmé ⇢ Rent, Bookings, Subscriptions
- Recovery → Rent (`RentLedger`), Invoicing (`InvoiceLedger`), Organizations (`OrganizationDirectory`) : lecture seule (ADR 0023, ADR 0028)
- Recovery → Mandates (`MandateDirectory::coveringUnits`), Properties (`UnitDirectory::findMany`) : lecture seule, balance âgée (amendement du 2026-12-12)
- Invoicing → Organizations (`MembershipDirectory`, `OrganizationDirectory`), Leases (`LeaseDirectory`, `LeaseParticipants`), Mandates (`MandateDirectory`), Catalog (`TermDirectory`) : lecture seule (ADR 0028)
- Invoicing ⇢ `InvoiceOverdue` ⇢ Notifications (ADR 0028)
- Rent ⇢ AvisImpayé ⇢ Recovery (`InstallmentOverdue`, ADR 0026)
- Properties ⇢ BienPublié ⇢ Listings
- Leases, Rent, Recovery, Documents, Maintenance, Bookings ⇢ événements ⇢ Notifications ; Identity ⇢ `AccountDeleted` ⇢ Notifications
- Maintenance → Parties (`PartyDirectory`, `PartyLinks` côté locataire), Properties (`UnitDirectory`), Leases (`LeaseDirectory`, `LeaseParticipants`), Mandates (`MandateDirectory`), Organizations (`MembershipDirectory`, `OrganizationDirectory`), Catalog (`TermDirectory`), Documents (`DocumentStore`, `Certificates`), Accounting (`Ledger`, `LedgerReader`, même transaction, ADR 0007) : lecture seule sauf le grand livre (ADR 0029)
- OwnerFunds → Accounting (`Ledger`, `LedgerReader`, `LedgerAggregates`), Mandates (`MandateDirectory`), Parties (`PartyDirectory::payoutAccount`), Invoicing (`ManagementFeeInvoices`), Organizations (`MembershipDirectory`, `OrganizationDirectory`), Rent (`OwnerBackfill`) ; Rent → Mandates (`MandateDirectory`, lecture seule) ; aucun module n'appelle OwnerFunds (ADR 0031)
- OwnerFunds ⇢ `PayoutExecuted`, `PayoutFailed`, `PayoutReturned`, `TrustFundsGapDetected` ⇢ Notifications (ADR 0031)
- Maintenance ⇢ `ServiceRequestReported`, `InterventionQualified`, `InterventionDeclined`, `VisitScheduled`, `VisitRescheduleRequested`, `InterventionCompleted`, `ApprovalDecided`, `ApprovalExpired` ⇢ Notifications (ADR 0029)
- Notifications → Identity (`User`), Organizations (`MembershipDirectory`, `OrganizationDirectory`), Leases (`LeaseDirectory`, `LeaseParticipants`), Parties (`PartyLinks`) : lecture seule (ADR 0027)
- Parties → Identity (`OwnerInvitations`, `ProfileRegistry`) ; Mandates → Parties (`OwnerLinks`), Identity (enum `OwnerAccessRole`), Organizations (`OrganizationDirectory`) : espace propriétaire, clé `MandateDirectory::visibleToOwner` (ADR 0032)
- Leases, Invoicing, Maintenance, Reporting → Mandates (`MandateDirectory::ownerScope`) ; Mandates, Maintenance → Documents (`DocumentStore::findMany`) ; Reporting → Leases (`LeaseDirectory::occupancyAt`), Properties (`UnitDirectory`), Identity (enum `OwnerAccessRole`) ; Reporting lit `payout_items` et `payout_batches` en SQL : lectures de l'espace propriétaire (ADR 0032, lot 2)

- Notifications → Mandates (`MandateDirectory::visibleToOwner`), Parties (`OwnerLinks`) ; OwnerFunds → Parties (`PartyBankAccounts`), Documents (`DocumentStore`), Mandates (`MandateDirectory`), Identity (enum `OwnerAccessRole`, `User`) ; Maintenance → Identity (`TwoFactorProofs`) ; Parties ⇢ `OwnerAccessRevoked` ⇢ OwnerFunds ; Mandates ⇢ `MandateEndRequested`, Maintenance ⇢ `ApprovalRequested`, Reporting ⇢ `ManagementReportPublished`, OwnerFunds ⇢ `PayoutAccountChange*` ⇢ Notifications (ADR 0032, lot 3)
- Charges → Accounting (`Ledger`, `LedgerReader`, `LedgerAggregates`), Rent (`ChargeProvisions`, `RentAdjustments`), Leases (`LeaseDirectory`, `LeaseParticipants`, `LeaseSchedule`), Properties (`UnitDirectory`), Mandates (`MandateDirectory`), Parties (`PartyDirectory`), Organizations (`MembershipDirectory`, `OrganizationDirectory`), Catalog (`TermDirectory`), Documents (`DocumentStore`, `IssuedDocuments`), Identity (`TwoFactorProofs`), Maintenance (`SupplierInvoiceDirectory`) : lecture seule sauf le grand livre et les lignes d'échéance de Rent (ADR 0034) ; Charges ⇢ `ChargeStatementIssued`, `ChargeRegularizationDue` ⇢ Notifications ; Reporting → Charges (`DeclaredExpenses`) ; aucun module n'appelle Charges, hors Reporting
- Notifications → Leases (`LeaseSchedule`, `LeaseParticipants::tenantsAtMany`), Properties (`UnitDirectory`), Mandates (`MandateDirectory::activeMandants`), Parties (`PartyDirectory`, `OwnerLinks::accountsOfMandants`), Documents (`DocumentStore`, enum `ScanStatus`) ; Messaging → Leases (`LeaseDirectory::find`), Mandates (`MandateDirectory::findMany`) : lecture seule (ADR 0033, lots 5 et 6)
Tout nouveau lien entre modules s'ajoute ici. Un cycle (A → B et B → A) est refusé : on passe par un événement.

### Reporting, exception aux frontières
Reporting lit les tables des autres modules en SQL (query builder ou vues), sans importer leurs modèles, pour les faits seulement (les montants passent par `LedgerAggregates`), et n'écrit jamais hors de ses propres tables (amendement ADR 0030). Les tableaux de bord agrègent plusieurs modules ; passer par cinq PublicApi produirait des N+1. Ses requêtes sont filtrées par organisation comme les autres (ADR 0006).

## Options écartées

- **13 modules** (première proposition) : Leases mêlait mandat, bail, état des lieux et signature ; Billing mêlait quittances réglementées, factures d'honoraires et passerelles de paiement ; l'abonnement apparaissait dans Agencies et Platform.
- **Paiements dans Rent** : Bookings et Subscriptions dépendraient de Rent pour encaisser.
- **Signature et scellement dans Shared** : c'est du métier (valeur probante, chaîne par organisation), pas de la technique.
- **Module Telemetry maison** : refaire un Sentry n'est pas le métier d'eGuardImmo.

## Conséquences

- Les modules se créent au fil des besoins par `php artisan make:module`, pas tous d'avance.
- La chaîne de hash de Documents s'ordonne par une séquence par organisation prise sous verrou, jamais par horodatage : l'ancienne chaîne, triée à la seconde, est invérifiable.

## Amendement du 2026-11-20 (ADR 0040)

- Lien Mandates → Documents étendu à `DocumentStore::find` (état de l'analyse antivirus d'une pièce déposée : partage au mandant, avenant signé). Aucun autre lien nouveau ; OwnerFunds lit les mandats par `MandateDirectory` et Notifications écoute `MandateDocumentShared`.

## Amendement du 2026-11-21 (ADR 0037)

- Modules Privacy et Operations (famille Plateforme). Aucun module n'appelle Privacy ni Operations ; les actions à double validation s'enregistrent dans `App\Shared\Approval\ApprovalHandlers`.
- Subscriptions : Organizations, Properties, Leases, Inspections, Documents → Subscriptions (`Entitlements`) ; Organizations ⇢ `OrganizationCreated` ⇢ Subscriptions (remplace « Subscriptions → Organizations »).
- Privacy → Identity (`AccountDataExport`, `AccountContacts`, `AccountErasure`), Messaging (`SupportTicketsOf`), Notifications (`AccountNotificationData`), Organizations, Parties (organisations liées au compte), lecture seule ; Privacy, Organizations ⇢ événements ⇢ Notifications.
- Operations → Identity (opérateurs, rôles, preuve), Documents (`ScannerStatus`), Notifications (`MailHealth`, lecture de l'état du courrier sans appel au fournisseur : lien ajouté à l'ADR 0037, décision hors ADR).
- Reporting lit en SQL les comptes de `organizations`, `users`, `subscriptions`, `support_tickets`, `privacy_requests` pour `/console/overview`.

## Amendement du 2026-11-21 (ADR 0039)

- Module **Investments** (famille Gestion) : coût de revient et prêts immobiliers. Liens : Investments → Organizations (`OrganizationDirectory`, `MembershipDirectory`), Properties (`UnitDirectory`), Documents (`DocumentStore`). Investments n'importe ni Accounting ni aucun module métier et n'écrit jamais au grand livre.
- Tax (« aide à la déclaration des revenus fonciers par juridiction ») → Accounting (`LedgerAggregates::collectedByComponent`, ajout de l'ADR 0039 ; `LedgerReader`), Charges (`ExpenseFacts`, `DeclaredExpenses`), Maintenance (`SupplierInvoiceDirectory::ownerSharesBetween`), Investments (`LoanCosts`), Leases (`LeaseSchedule`, `LeaseDirectory`), Mandates (`MandateDirectory::ownerScope`), Properties (`UnitDirectory`, `OwnershipDirectory::ownersAtMany`), Parties, Catalog, Documents (`DocumentStore`, `IssuedDocuments`). Tax ⇢ `TaxStatementPublished` ⇢ Notifications.
- Reporting → Investments (`LoanCosts`, `Acquisitions`), Leases (`LeaseSchedule::activeBetween` et `linesBetweenMany`, `LeaseDirectory::occupiedBetween` et `findMany`, `LeaseData::noticeReceivedOn` ajouté), Charges (`DeclaredExpenses`, `ExpenseFacts`), Maintenance (`SupplierInvoiceDirectory`), Catalog (`TermDirectory`) ; tout par `PublicApi`, `Data` et `Enums` (`ReportingArchitectureTest`). Reporting écrit désormais `forecast_assumptions` (modèle propre, `Auditable`).

## Amendement du 2026-11-21 (ADR 0032)

- Reporting → Maintenance (`OwnerApprovals::pendingCount`, nouvelle PublicApi en lecture seule : devis en attente du mandant) et Rent (`RentLedger`, échéances impayées d'un bail), pour `/owner/home` ; Reporting → Leases (`LeaseSchedule`, `LeaseDirectory`, `LeaseParticipants`), Parties (`PartyDirectory`), Properties (`UnitDirectory`) et Mandates (`MandateDirectory`) pour les lots et le mandat. Mandates ⇢ `MandateEndRequestDecided` ⇢ Notifications. Aucun cycle : Maintenance et Rent n'appellent pas Reporting.

## Amendement du 2026-11-21 (ADR 0041)

- Modules Geography, Listings et Bookings créés. Liens : Listings → Geography (`CityDirectory`, `CityData` : commune d'une annonce), Organizations (`OrganizationDirectory::names` : nom d'agence affiché) et Identity (`ErrorCode`, événement `AccountDeleted`, modèle `User`) ; Bookings → Listings (`ListingDirectory`, `ListingBookingData`, `ListingSummaryData`, enums `CancellationPolicy` et `ListingKind`) et Identity (modèle `User`), lecture seule ; Geography ne dépend d'aucun module. Le lien Listings → Properties de la liste ci-dessus (`BienPublié`) n'est pas codé dans cette tranche.
- Listings ⇢ `VisitRequested` (sans consommateur tant que Messaging et Notifications ne l'écoutent pas) ; Bookings ⇢ `BookingCreated`, `BookingConfirmed`, `BookingCancelled` (vers Notifications, non écoutés pour l'instant). Payments ⇢ `PaiementConfirmé` ⇢ Bookings reste à créer avec Payments (`ConfirmBooking` attend cet événement).

## Amendement du 2026-12-12 (galerie des biens)

- Properties → Documents (`DocumentStore` : `store`, `stream`, `purge`, `findMany` ; `FileSource`, `DocumentSubject`, `StoredFileData`, enum `FileCategory`) : photos de lots, table `unit_photos` (`stored_file_id` sans clé étrangère, ADR 0001). Le fichier est stocké en catégorie `supporting` sur le sujet `unit`, réencodé sans EXIF ni GPS par Documents, avec une conservation échue le jour du dépôt : la suppression d'une photo purge le fichier par `DocumentStore::purge`, jamais par la purge anticipée. Aucun cycle : Documents n'appelle pas Properties.

## Amendement du 2026-12-13 (parc de biens composé)

- La liste et la fiche composées du parc (`GET /org/{organization}/reporting/portfolio` et `/portfolio/{unit}`) vivent dans Reporting : Properties ne peut pas lire Leases, Mandates ni Rent sans cycle. Liens utilisés, en lecture seule et par `PublicApi`, `Data` et `Enums` : Reporting → Properties (`UnitDirectory::portfolio` et `portfolioUnit`, `PortfolioUnitData`), Leases (`LeaseDirectory::occupancyAt` et `findMany`, `LeaseParticipants`, `LeaseSchedule::linesBetweenMany` pour le loyer contractuel, enum `LettingKind` ajouté), Rent (`RentLedger::unpaidInstallments` pour la dette échue, une lecture groupée par pages), Mandates, Parties, Accounting (`LedgerAggregates::movements`, `LedgerReader::depositBalance`). Aucun montant lu en SQL ; les comptes de la fiche (encaissements, documents, interventions) sont des faits au sens de l'ADR 0030. Aucun cycle : aucun de ces modules n'appelle Reporting.

## Amendement du 2026-12-13 (écrans mandants et mandats de l'agence)

- Les listes, fiches et l'aperçu de résiliation composés (`GET /org/{organization}/reporting/mandants`, `/mandants/{mandant}`, `/mandates`, `/mandates/{mandate}`, `/mandates/{mandate}/termination-preview`) vivent dans Reporting, en lecture seule. Lien nouveau : Reporting → OwnerFunds, par `PublicApi` et `Data` seulement (`OwnerPayoutDirectory` : reversements d'un mandant et estimation des honoraires du mois) ; aucun cycle, OwnerFunds n'appelle pas Reporting. Lectures ajoutées aux PublicApi existantes : `MandateDirectory::records` et `documents`, `PartyDirectory::contactCards`, `LedgerAggregates::depositsByLeases`. Reporting lit aussi `LedgerReader::ownerFundsCutoverAt` (accès lecture du grand livre).

## Amendement du 2026-12-13 (écrans locataires, baux, congés et états des lieux)

- Les lectures composées `GET /org/{organization}/reporting/tenants`, `/tenants/{party}`, `/leases`, `/leases/{lease}`, `/notices` et `/inspections` vivent dans Reporting, en lecture seule. Lien nouveau : Reporting → Inspections, par `PublicApi`, `Data` et `Enums` (`InspectionDirectory::all`, ajouté : compte des signataires sans leur nom ni le fichier). PublicApi ajoutée dans Leases : `RegimeRules` (préavis légal, prochaine date de révision) ; paramètre `since` ajouté à `RentLedger::payerStandings`. Faits lus en SQL au sens de l'ADR 0030, jamais un montant : `leases`, `lease_parties`, `lease_terms` (date de la dernière révision), `lease_notice_requests`, `certificates`, `parties`, `party_contact_categories`, `mandates`, `installments`, `rent_payments`, `rent_payment_allocations`, `recovery_cases`, `recovery_acts`, `listings`, `library_documents`, `conversations`, `inspections`. Aucun cycle : aucun de ces modules n'appelle Reporting.


## Amendement du 2026-12-13 (écrans reversements, honoraires, comptes rendus, fonds de tiers et clôture)

- Les lectures composées `GET /org/{organization}/reporting/funds/{payouts,payouts/history,payouts/mandants/{mandant},payouts/batches/{batch},fees,trust,closing}` et `/management-reports/overview` vivent dans Reporting, en lecture seule, réservées aux agences. Reporting → OwnerFunds reste limité à `PublicApi` et `Data` : `OwnerFeeDirectory` (honoraires par mandat et par lot), `OwnerPayoutDirectory` (lots, virements, retenues) et `OwnerClosingDirectory` (motifs de blocage de la clôture, compte de tiers). Reporting n'importe pas Banking : `Banking\PublicApi\TrustAccountStatus` (quatre derniers caractères, dernier rapprochement validé) est lue par OwnerFunds, déjà liée à Banking. Lecture ajoutée à Accounting : `LedgerAggregates::thirdPartyHoldings`. Faits lus en SQL au sens de l'ADR 0030, jamais un montant : `installments`, `recovery_cases`, `recovery_acts`, `bank_statement_lines`, `rent_receipts`. Aucune écriture et aucun cycle.

## Amendement du 2026-12-14 (écrans finances de l'agence : encaissements et paiements en ligne)

- Encaissements : la liste et la simulation de saisie composées (`GET /org/{organization}/reporting/collections` et `/collections/preview`) vivent dans Reporting, en lecture seule, réservées aux agences : Rent ne peut lire ni Banking ni OwnerFunds sans cycle. Aucun lien nouveau entre modules : Reporting n'importe toujours pas Banking, le pointage passe par `OwnerFunds\PublicApi\CollectionReconciliation` (OwnerFunds → Banking, lien existant, `BankReconciliationStatus::entryStates`). PublicApi ajoutées aussi : `Rent\PublicApi\PaymentDirectory` et `OwnerFunds\PublicApi\PaymentFeeEstimator` (honoraire proportionnel estimé, la facturation reste mensuelle). Aucune écriture et aucun cycle.
- Paiements en ligne : liens nouveaux Payments → Parties (`PartyDirectory`) et Properties (`UnitDirectory`), en lecture seule, pour les noms de la liste composée `GET /org/{organization}/online-payments/overview`. Aucun cycle : Parties et Properties n'appellent pas Payments.

## Amendement du 2026-12-21 (avis et photos d'annonce, ADR 0041)

- Les avis des annonces (`listing_reviews`) sont hébergés par Listings, non par Bookings comme le tableau ci-dessus le prévoyait : ils se lisent et s'écrivent depuis la fiche publique, et un avis sans séjour reste possible.
- Listings → Organizations (`MembershipDirectory::membershipsOf` : un membre d'une organisation ne note pas l'annonce de la sienne). Lecture seule.
- Séjour vérifié sans cycle : Listings déclare le contrat `Listings\PublicApi\StayVerifier` (`hasCompletedStay`), Bookings l'implémente (`Bookings\Queries\CompletedStays`, réservation `completed` du compte sur l'annonce) et le lie dans son `BookingsServiceProvider`. Bookings → Listings reste le seul sens de dépendance ; Listings n'importe rien de Bookings.

## Amendement du 2026-12-22 (carte, agences publiques et favoris filtrés, ADR 0041)

- Listings → Organizations élargi : nouvelle `PublicApi\AgencyDirectory` (`refs`, `among`, `find`) qui renvoie `Data\PublicAgencyData` (nom commercial, identité légale publique, téléphone et e-mail seulement s'ils sont publics, `organizationId` pour relier les annonces). Organizations héberge la fiche publique (`organization_public_profiles`, `PUT /org/{organization}/public-profile`) ; Listings n'a aucune table d'agence.
- Listings → Geography élargi : `CityDirectory::idsWithin` (communes dans un rectangle, pour la carte) et `CityDirectory::zoneOf` (département d'une adresse, `Data\ZoneData`) ; `CityData` porte désormais `region`, `latitude`, `longitude`. Geography ne dépend toujours d'aucun module.
- Aucune clé étrangère entre modules hors `organization_id` : `agency_reports.agency_organization_id` pointe vers `organizations` (exception d'`organization_id`).

## Amendement du 2026-12-22 (invitations reçues du compte, ADR 0046)

- La liste et les actions composées `GET /me/invitations` et `POST /me/invitations/{invitation}/{acceptance,refusal,dismissal}` vivent dans Parties, qui regroupe les trois sortes d'invitation (équipe, propriétaire, locataire) : liens nouveaux Parties → Organizations (`PublicApi\MemberInvitations`) et Parties → Identity (`PublicApi\AccountInvitations`). Aucun cycle : ni Organizations ni Identity n'appellent Parties.
- Organizations → Identity et Parties → Identity existaient déjà ; aucune autre dépendance n'est ajoutée. Les écritures sur les invitations restent dans le module propriétaire (Identity pour locataire et propriétaire, Organizations pour l'équipe).

## Amendement du 2026-12-22 (transfert de propriété d'agence, ADR 0047)

- Organizations → Identity : `PublicApi\AccountPasswords::verify` et `Enums\PasswordCheck` (le destinataire confirme son mot de passe). La vérification réutilise le verrou progressif du compte ; Organizations ne lit jamais le hachage.
- Notifications → Organizations : événements `OwnershipTransferInitiated` et `OwnershipTransferClosed`, uniquement. Aucun cycle.

## Amendement du 2026-12-22 (stock d'articles, ADR 0046)

- Nouveau module **Inventory** (famille Gestion) : articles de consommation et d'équipement d'une organisation, mouvements de stock. Ne reprend pas « Inventory » de l'ancienne API (inventaire des biens, resté dans Properties).
- Inventory → Parties (`PartyDirectory` : fournisseur d'un article), Properties (`UnitDirectory` : bien et lot), Organizations (`MembershipDirectory` : rôle du membre pour les policies, `OrganizationDirectory` : devise) : lecture seule. Aucun module n'appelle Inventory, aucun événement.

## Amendement du 2026-12-22 (lien annonce ↔ lot, ADR 0041)

- Listings → Properties (`UnitDirectory::find` : le lot d'une annonce appartient à l'organisation courante et n'est pas archivé) : lecture seule, uniquement la `PublicApi`. Properties n'appelle pas Listings (BienPublié reste un événement) : pas de cycle.

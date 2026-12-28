import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../housekeeping/housekeeping_route_names.dart';
import '../incidents/incidents_route_names.dart';
import '../inspections/inspections_route_names.dart';
import 'menu_entry.dart';

/// Registre déclaratif du menu agence. Un domaine sans entrée n'est pas
/// affiché : brancher un chantier = ajouter ses entrées dans la liste du
/// domaine (titre, sous-titre, icône, route), rien d'autre.
const List<AgencyMenuDomain> agencyMenuDomains = [
  AgencyMenuDomain(
    id: 'spaces',
    title: 'Espaces',
    entries: [
      AgencyMenuEntry(
        title: 'Changer d’espace',
        subtitle: 'Locataire, propriétaire, voyageur ou autre agence',
        icon: Icons.swap_horiz_rounded,
        route: RouteName.spaceChoice,
      ),
    ],
  ),
  AgencyMenuDomain(
    id: 'tenants',
    title: 'Locataires et recouvrement',
    entries: [
      AgencyMenuEntry(
        title: 'Locataires',
        subtitle: 'Fiches, coordonnées et historique',
        icon: Icons.people_outline_rounded,
        route: RouteName.agencyTenantsHome,
      ),
      AgencyMenuEntry(
        title: 'Recouvrement',
        subtitle: 'Dossiers, relances et balance âgée',
        icon: Icons.gavel_rounded,
        route: RouteName.agencyRecoveryHome,
      ),
    ],
  ),
  AgencyMenuDomain(
    id: 'properties',
    title: 'Biens et baux',
    entries: [
      AgencyMenuEntry(
        title: 'Biens et lots',
        subtitle: 'Parc, lots et caractéristiques',
        icon: Icons.apartment_outlined,
        route: RouteName.agencyPropertiesHome,
      ),
      AgencyMenuEntry(
        title: 'Baux',
        subtitle: 'Contrats, échéances et renouvellements',
        icon: Icons.description_outlined,
        route: RouteName.agencyLeasesHome,
      ),
      AgencyMenuEntry(
        title: 'Annonces',
        subtitle: 'Publications et demandes reçues',
        icon: Icons.campaign_outlined,
        route: RouteName.agencyListingsHome,
      ),
    ],
  ),
  AgencyMenuDomain(
    id: 'maintenance',
    title: 'Visites, interventions et planning',
    entries: [
      AgencyMenuEntry(
        title: 'Visites',
        subtitle: 'Rendez-vous et comptes rendus',
        icon: Icons.event_available_outlined,
        route: RouteName.agencyVisitsHome,
      ),
      AgencyMenuEntry(
        title: 'Maintenance',
        subtitle: 'Journal, équipements et plans',
        icon: Icons.build_outlined,
        route: RouteName.agencyMaintenanceHome,
      ),
      AgencyMenuEntry(
        title: 'Devis',
        subtitle: 'Devis des prestataires à examiner',
        icon: Icons.request_quote_outlined,
        route: RouteName.agencyQuotes,
      ),
      AgencyMenuEntry(
        title: 'Fournisseurs',
        subtitle: 'Prestataires, artisans et contrats',
        icon: Icons.engineering_outlined,
        route: RouteName.agencySuppliers,
      ),
      AgencyMenuEntry(
        title: 'Planning',
        subtitle: 'Agenda et tâches de l’équipe',
        icon: Icons.calendar_month_outlined,
        route: RouteName.agencyPlanningHome,
      ),
      AgencyMenuEntry(
        title: 'Ménage',
        subtitle: 'Tâches, chambres et statistiques',
        icon: Icons.cleaning_services_outlined,
        route: HousekeepingRoutes.menage,
      ),
      AgencyMenuEntry(
        title: 'Entretiens',
        subtitle: 'Nettoyages et remises en état',
        icon: Icons.handyman_outlined,
        route: HousekeepingRoutes.entretiens,
      ),
      AgencyMenuEntry(
        title: 'Incidents',
        subtitle: 'Dégâts et anomalies signalés',
        icon: Icons.report_problem_outlined,
        route: IncidentRoutes.list,
      ),
      AgencyMenuEntry(
        title: 'Demandes de service',
        subtitle: 'Demandes des locataires à traiter',
        icon: Icons.support_agent_outlined,
        route: RouteName.agencyTenantRequests,
      ),
    ],
  ),
  AgencyMenuDomain(
    id: 'money',
    title: 'Argent',
    entries: [
      AgencyMenuEntry(
        title: 'Argent',
        subtitle: 'Loyers, factures, charges, banque et comptabilité',
        icon: Icons.account_balance_wallet_outlined,
        route: RouteName.agencyMoneyHome,
      ),
    ],
  ),
  AgencyMenuDomain(
    id: 'documents',
    title: 'Documents et mandats',
    entries: [
      AgencyMenuEntry(
        title: 'Documents',
        subtitle: 'Bibliothèque et dossiers',
        icon: Icons.folder_open_outlined,
        route: RouteName.agencyDocumentsHome,
      ),
      AgencyMenuEntry(
        title: 'États des lieux',
        subtitle: 'Entrées, sorties et incidents',
        icon: Icons.fact_check_outlined,
        route: RouteName.agencyInspections,
      ),
      AgencyMenuEntry(
        title: 'Check-out',
        subtitle: 'Sorties à venir et états des lieux de sortie',
        icon: Icons.logout_rounded,
        route: InspectionRoutes.exits,
      ),
      AgencyMenuEntry(
        title: 'Mandats',
        subtitle: 'Mandats de gestion et propriétaires',
        icon: Icons.handshake_outlined,
        route: RouteName.agencyMandatesHome,
      ),
    ],
  ),
  AgencyMenuDomain(
    id: 'reports',
    title: 'Rapports',
    entries: [
      AgencyMenuEntry(
        title: 'Rapports et attestations',
        subtitle: 'Registres, synthèses et attestations',
        icon: Icons.assessment_outlined,
        route: RouteName.agencyReportsHome,
      ),
    ],
  ),
  AgencyMenuDomain(
    id: 'communication',
    title: 'Communication',
    entries: [
      AgencyMenuEntry(
        title: 'Messagerie',
        subtitle:
            'Conversations avec locataires, propriétaires et prestataires',
        icon: Icons.chat_bubble_outline_rounded,
        route: RouteName.agencyMessages,
      ),
      AgencyMenuEntry(
        title: 'Notifications',
        subtitle: 'Alertes et rappels de l’agence',
        icon: Icons.notifications_none_rounded,
        route: RouteName.notifications,
      ),
      AgencyMenuEntry(
        title: 'Campagnes',
        subtitle: 'Annonces aux locataires et aux propriétaires',
        icon: Icons.campaign_outlined,
        route: RouteName.agencyCampaigns,
      ),
    ],
  ),
  AgencyMenuDomain(
    id: 'agency',
    title: 'Agence',
    entries: [
      AgencyMenuEntry(
        title: 'Informations et logo',
        subtitle: 'Identité, coordonnées et fuseau horaire',
        icon: Icons.apartment_outlined,
        route: RouteName.agencyOrganization,
      ),
      AgencyMenuEntry(
        title: 'Mes agences',
        subtitle: 'Créer, modifier et transférer vos agences',
        icon: Icons.domain_outlined,
        route: RouteName.agencyAgencies,
      ),
      AgencyMenuEntry(
        title: 'Paramètres',
        subtitle: 'Facturation, charges, dépôt, IRL et notifications',
        icon: Icons.tune_rounded,
        route: RouteName.agencySettings,
      ),
      AgencyMenuEntry(
        title: 'Équipe et rôles',
        subtitle: 'Membres, invitations et droits',
        icon: Icons.groups_outlined,
        route: RouteName.agencyTeam,
      ),
      AgencyMenuEntry(
        title: 'Abonnement',
        subtitle: 'Offre, consommation et factures',
        icon: Icons.workspace_premium_outlined,
        route: RouteName.agencySubscription,
      ),
      AgencyMenuEntry(
        title: 'Journal d’activité',
        subtitle: 'Qui a fait quoi dans l’agence',
        icon: Icons.history_rounded,
        route: RouteName.agencyActivity,
      ),
    ],
  ),
  AgencyMenuDomain(
    id: 'account',
    title: 'Mon compte',
    entries: [
      AgencyMenuEntry(
        title: 'Compte et sécurité',
        subtitle: 'Profil, mot de passe, double authentification, appareils',
        icon: Icons.person_outline_rounded,
        route: RouteName.agencyAccount,
      ),
      AgencyMenuEntry(
        title: 'Préférences de notification',
        subtitle: 'Canaux et types d’alertes',
        icon: Icons.tune_rounded,
        route: RouteName.accountNotificationPrefs,
      ),
      AgencyMenuEntry(
        title: 'Aide et support',
        subtitle: 'Mes demandes d’assistance, contact',
        icon: Icons.support_agent_rounded,
        route: RouteName.support,
      ),
    ],
  ),
];

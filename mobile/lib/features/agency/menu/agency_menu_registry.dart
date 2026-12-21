import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import 'menu_entry.dart';

/// Registre déclaratif du menu agence. Un domaine sans entrée n'est pas
/// affiché : brancher un chantier = ajouter ses entrées dans la liste du
/// domaine (titre, sous-titre, icône, route), rien d'autre.
const List<AgencyMenuDomain> agencyMenuDomains = [
  AgencyMenuDomain(
    id: 'tenants',
    title: 'Locataires et recouvrement',
    entries: [],
  ),
  AgencyMenuDomain(id: 'properties', title: 'Biens et baux', entries: []),
  AgencyMenuDomain(
    id: 'maintenance',
    title: 'Visites, interventions et planning',
    entries: [],
  ),
  AgencyMenuDomain(id: 'money', title: 'Argent', entries: []),
  AgencyMenuDomain(id: 'documents', title: 'Documents et mandats', entries: []),
  AgencyMenuDomain(id: 'reports', title: 'Rapports', entries: []),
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

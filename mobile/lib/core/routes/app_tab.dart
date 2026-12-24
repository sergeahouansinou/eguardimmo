import 'package:flutter/material.dart';

import 'app_routes.dart';

/// Les onglets de la coquille ; [AppSpace] fixe ceux affichés ensemble.
enum AppTab(
  final String route,
  final String label,
  final IconData icon,
  final IconData selectedIcon,
) {
  explore(
    RouteName.explore,
    'Accueil',
    IconData(0xf447, fontFamily: 'AuthIcons'),
    IconData(0xf6ca, fontFamily: 'AuthIcons'),
  ),
  listings(
    RouteName.listings,
    'Annonces',
    IconData(0xf804, fontFamily: 'AuthIcons'),
    IconData(0xf804, fontFamily: 'AuthIcons'),
  ),
  videos(
    RouteName.videos,
    'Vidéos',
    IconData(0xf771, fontFamily: 'AuthIcons'),
    IconData(0xf772, fontFamily: 'AuthIcons'),
  ),
  map(
    RouteName.map,
    'Explorer',
    IconData(0xf703, fontFamily: 'AuthIcons'),
    IconData(0xf704, fontFamily: 'AuthIcons'),
  ),
  stays(
    RouteName.stays,
    'Séjours',
    Icons.calendar_month_outlined,
    Icons.calendar_month_rounded,
  ),
  messages(
    RouteName.messages,
    'Messages',
    Icons.chat_bubble_outline_rounded,
    Icons.chat_bubble_rounded,
  ),
  account(
    RouteName.account,
    'Compte',
    IconData(0xf47d, fontFamily: 'AuthIcons'),
    IconData(0xf47e, fontFamily: 'AuthIcons'),
  ),
  tenantHome(
    RouteName.tenantHome,
    'Biens',
    IconData(0xf447, fontFamily: 'AuthIcons'),
    IconData(0xf6ca, fontFamily: 'AuthIcons'),
  ),
  tenantRent(
    RouteName.tenantRent,
    'Quittances',
    IconData(0xf638, fontFamily: 'AuthIcons'),
    IconData(0xf639, fontFamily: 'AuthIcons'),
  ),
  tenantRequests(
    RouteName.tenantRequests,
    'Incidents',
    IconData(0xf660, fontFamily: 'AuthIcons'),
    IconData(0xf661, fontFamily: 'AuthIcons'),
  ),
  tenantDocuments(
    RouteName.tenantDocuments,
    'Documents',
    IconData(0xf38a, fontFamily: 'AuthIcons'),
    IconData(0xf435, fontFamily: 'AuthIcons'),
  ),
  tenantMore(
    RouteName.tenantMore,
    'Plus',
    IconData(0xf46a, fontFamily: 'AuthIcons'),
    IconData(0xf46a, fontFamily: 'AuthIcons'),
  ),
  ownerHome(
    RouteName.ownerHome,
    'Accueil',
    IconData(0xf447, fontFamily: 'AuthIcons'),
    IconData(0xf6ca, fontFamily: 'AuthIcons'),
  ),
  ownerProperties(
    RouteName.ownerProperties,
    'Biens',
    IconData(0xf8b5, fontFamily: 'AuthIcons'),
    IconData(0xf8b5, fontFamily: 'AuthIcons'),
  ),
  ownerStatement(
    RouteName.ownerStatement,
    'Relevés',
    IconData(0xf638, fontFamily: 'AuthIcons'),
    IconData(0xf639, fontFamily: 'AuthIcons'),
  ),
  ownerPayouts(
    RouteName.ownerPayouts,
    'Virements',
    IconData(0xf50b, fontFamily: 'AuthIcons'),
    IconData(0xf50b, fontFamily: 'AuthIcons'),
  ),
  ownerMore(
    RouteName.ownerMore,
    'Plus',
    IconData(0xf46a, fontFamily: 'AuthIcons'),
    IconData(0xf46a, fontFamily: 'AuthIcons'),
  ),
  ownerDocuments(
    RouteName.ownerDocuments,
    'Documents',
    IconData(0xf38a, fontFamily: 'AuthIcons'),
    IconData(0xf435, fontFamily: 'AuthIcons'),
  ),
  ownerTax(
    RouteName.ownerTax,
    'Fiscalité',
    IconData(0xf73f, fontFamily: 'AuthIcons'),
    IconData(0xf73f, fontFamily: 'AuthIcons'),
  ),
  agencyHome(
    RouteName.agencyHome,
    'Pouls',
    Icons.monitor_heart_outlined,
    Icons.monitor_heart_rounded,
  ),
  agencyUnpaid(
    RouteName.agencyUnpaid,
    'Impayés',
    Icons.warning_amber_rounded,
    Icons.warning_rounded,
  ),
  agencyInterventions(
    RouteName.agencyInterventions,
    'Interventions',
    Icons.build_circle_outlined,
    Icons.build_circle_rounded,
  ),
  agencyPortfolio(
    RouteName.agencyPortfolio,
    'Biens',
    Icons.apartment_outlined,
    Icons.apartment_rounded,
  ),
  agencyMenu(
    RouteName.agencyMenu,
    'Menu',
    Icons.grid_view_outlined,
    Icons.grid_view_rounded,
  );

  bool get opensMenu => this == tenantMore || this == ownerMore;

  static AppTab? named(String? route) {
    for (final tab in values) {
      if (tab.route == route) return tab;
    }
    return null;
  }
}

/// Jeu d'onglets d'une coquille : Messages et Compte sont communs, le reste
/// dépend de l'espace (voyageur, locataire, propriétaire ou agence). [hidden] liste les écrans de
/// l'espace servis dans la même coquille sans figurer dans la barre.
enum AppSpace(final List<AppTab> tabs, {final List<AppTab> hidden = const []}) {
  general(
    [
      AppTab.explore,
      AppTab.listings,
      AppTab.videos,
      AppTab.map,
      AppTab.account,
    ],
    hidden: [AppTab.stays, AppTab.messages],
  ),
  tenant([
    AppTab.tenantHome,
    AppTab.tenantRent,
    AppTab.tenantRequests,
    AppTab.tenantDocuments,
    AppTab.tenantMore,
  ]),
  owner(
    [
      AppTab.ownerHome,
      AppTab.ownerProperties,
      AppTab.ownerStatement,
      AppTab.ownerPayouts,
      AppTab.ownerMore,
    ],
    hidden: [AppTab.ownerDocuments, AppTab.ownerTax],
  ),
  agency([
    AppTab.agencyHome,
    AppTab.agencyUnpaid,
    AppTab.agencyInterventions,
    AppTab.agencyPortfolio,
    AppTab.agencyMenu,
  ]);

  List<AppTab> get all => [...tabs, ...hidden];

  static AppSpace of(AppTab tab) {
    if (general.all.contains(tab)) return general;
    if (tenant.all.contains(tab)) return tenant;
    return owner.all.contains(tab) ? owner : agency;
  }
}

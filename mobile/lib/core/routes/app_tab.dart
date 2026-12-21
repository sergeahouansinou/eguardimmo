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
    'Accueil',
    Icons.home_outlined,
    Icons.home_rounded,
  ),
  tenantRent(
    RouteName.tenantRent,
    'Loyers',
    Icons.receipt_long_outlined,
    Icons.receipt_long_rounded,
  ),
  tenantRequests(
    RouteName.tenantRequests,
    'Demandes',
    Icons.build_outlined,
    Icons.build_rounded,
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

  static AppTab? named(String? route) {
    for (final tab in values) {
      if (tab.route == route) return tab;
    }
    return null;
  }
}

/// Jeu d'onglets d'une coquille : Messages et Compte sont communs, le reste
/// dépend de l'espace (voyageur ou locataire). [hidden] liste les écrans de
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
    AppTab.messages,
    AppTab.account,
  ]),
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
    return tenant.tabs.contains(tab) ? tenant : agency;
  }
}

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
    'Explorer',
    Icons.search_rounded,
    Icons.search_rounded,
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
    Icons.person_outline_rounded,
    Icons.person_rounded,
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
/// dépend de l'espace (voyageur ou locataire).
enum AppSpace(final List<AppTab> tabs) {
  general([AppTab.explore, AppTab.stays, AppTab.messages, AppTab.account]),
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

  static AppSpace of(AppTab tab) {
    if (general.tabs.contains(tab)) return general;
    return tenant.tabs.contains(tab) ? tenant : agency;
  }
}

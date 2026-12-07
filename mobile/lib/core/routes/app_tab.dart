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
  ]);

  static AppSpace of(AppTab tab) =>
      tenant.tabs.contains(tab) && !general.tabs.contains(tab)
      ? tenant
      : general;
}

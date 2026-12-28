import 'package:flutter/material.dart';

import '../../theme/app_palette.dart';
import 'glass_tab_bar.dart';
import 'system_tab_bar.dart';
import 'tab_item.dart';

/// Barre d'onglets de tous les espaces. Sur Android, barre plate posée sous le
/// contenu. Sur iOS, barre flottante à fond transparent, sous laquelle les pages
/// défilent : `UITabBar` natif (Liquid Glass) à partir d'iOS 26, barre en verre
/// dessinée par Flutter avant.
class const ShellTabBar({
  super.key,
  required final List<TabItem> items,
  required final int index,
  required final ValueChanged<int> onChanged,
  final bool? system,
}) extends StatelessWidget {
  static const double sideInset = 15;
  static const double _glassGap = 10;
  static const double _minBottom = 12;

  static bool isFlat(BuildContext context) =>
      Theme.of(context).platform == TargetPlatform.android;

  /// Hauteur occupée en bas de l'écran, zone sûre comprise : à ajouter au
  /// pied du contenu qui défile dessous.
  static double reserve(BuildContext context, {bool? system}) {
    if (system ?? SystemTabBar.isSupported) return SystemTabBar.height;
    final safe = MediaQuery.paddingOf(context).bottom;
    return GlassTabBar.height +
        _glassGap +
        (safe < _minBottom ? _minBottom : safe);
  }

  @override
  Widget build(BuildContext context) {
    if (isFlat(context)) return _flat(context);
    final native = system ?? SystemTabBar.isSupported;
    if (native) {
      return SizedBox(
        height: SystemTabBar.height,
        child: SystemTabBar(items: items, index: index, onChanged: onChanged),
      );
    }
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: _minBottom),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(sideInset, 0, sideInset, _glassGap),
        child: GlassTabBar(items: items, index: index, onChanged: onChanged),
      ),
    );
  }

  Widget _flat(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: NavigationBar(
        selectedIndex: index,
        backgroundColor: p.navBackground,
        surfaceTintColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: onChanged,
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.activeIcon, color: p.link),
              label: item.label,
            ),
        ],
      ),
    );
  }
}

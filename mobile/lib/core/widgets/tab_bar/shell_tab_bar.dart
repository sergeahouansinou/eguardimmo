import 'package:flutter/widgets.dart';

import 'glass_tab_bar.dart';
import 'system_tab_bar.dart';
import 'tab_item.dart';

/// Barre d'onglets de la coquille voyageur : `UITabBar` natif (Liquid Glass)
/// sur iOS 26 et plus, barre en verre dessinée par Flutter ailleurs. Fond
/// transparent : le contenu des pages défile dessous, jusqu'au bas de l'écran.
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
}

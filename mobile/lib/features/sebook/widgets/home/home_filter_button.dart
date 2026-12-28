import 'package:flutter/material.dart';

import 'home_style.dart';

/// Bouton carré 40×40 à droite de la recherche ; une pastille indique le nombre
/// de filtres actifs.
class const HomeFilterButton({
  super.key,
  required final VoidCallback onTap,
  final int count = 0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: count == 0
          ? 'Filtrer les annonces'
          : 'Filtrer les annonces, $count actif${count > 1 ? 's' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: HomeLayout.tapTarget,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: HomeColors.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: HomeColors.control),
                  ),
                  child: Icon(
                    HomeIcons.filter,
                    size: 20,
                    color: HomeColors.accentDark,
                  ),
                ),
                if (count > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: HomeColors.accentFill,
                        borderRadius: BorderRadius.all(Radius.circular(8)),
                      ),
                      child: Text(
                        '$count',
                        style: const TextStyle(
                          fontSize: 10,
                          height: 14 / 10,
                          fontWeight: FontWeight.w600,
                          color: HomeColors.onAccent,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

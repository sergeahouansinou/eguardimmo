import 'package:flutter/material.dart';

import '../home/home_style.dart';
import 'map_style.dart';

const _controlBorder = Border.fromBorderSide(
  BorderSide(color: HomeColors.control),
);

/// Champ de recherche posé sur la carte : ouvre l'écran de saisie du lieu.
class const MapSearchBar({super.key, required final VoidCallback onTap})
    extends StatelessWidget {
  static const hint = 'Rechercher une ville ou un code postal…';

  @override
  Widget build(BuildContext context) => Positioned(
    left: MapLayout.sideInset,
    right: MapLayout.sideInset,
    top: MapLayout.searchTop,
    child: Semantics(
      button: true,
      label: 'Rechercher une ville ou un code postal',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: MapLayout.searchHeight),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: HomeColors.white,
            borderRadius: BorderRadius.circular(12),
            border: _controlBorder,
          ),
          child: const Row(
            spacing: 10,
            children: [
              Icon(HomeIcons.search, size: 19, color: HomeColors.muted),
              Expanded(
                child: Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    color: HomeColors.muted,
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

/// Bouton rond de la carte : filtres (avec pastille du nombre de filtres
/// actifs) et position.
class const MapRoundButton({
  super.key,
  required final double bottom,
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final int badge = 0,
  final bool pressed = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Positioned(
    right: MapLayout.controlRight,
    bottom: bottom,
    child: Tooltip(
      message: label,
      child: Semantics(
        button: true,
        toggled: pressed ? true : null,
        label: badge > 0
            ? '$label, $badge ${badge > 1 ? 'filtres actifs' : 'filtre actif'}'
            : label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: MapLayout.control,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: HomeColors.white,
                      border: _controlBorder,
                    ),
                    child: Icon(
                      icon,
                      size: 22,
                      color: pressed ? HomeColors.accent : HomeColors.text2,
                    ),
                  ),
                ),
                if (badge > 0)
                  Positioned(top: -2, right: -2, child: _Badge(badge)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class const _Badge(final int count) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 18),
    height: 18,
    padding: const EdgeInsets.symmetric(horizontal: 5),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: HomeColors.accent,
      borderRadius: BorderRadius.circular(9),
      boxShadow: const [BoxShadow(color: HomeColors.white, spreadRadius: 1.5)],
    ),
    child: Text(
      '$count',
      style: const TextStyle(
        fontSize: 11,
        height: 18 / 11,
        fontWeight: FontWeight.w700,
        color: HomeColors.white,
      ),
    ),
  );
}

/// « Rechercher dans cette zone » : apparaît quand la carte a bougé ; devient
/// « Recherche en cours… » pendant l'appel.
class const MapZonePill({
  super.key,
  required final bool busy,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Positioned(
    top: MapLayout.zoneTop,
    left: 0,
    right: 0,
    child: Center(
      child: Semantics(
        button: true,
        enabled: !busy,
        liveRegion: true,
        excludeSemantics: true,
        label: busy ? 'Recherche en cours…' : 'Rechercher dans cette zone',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: HomeColors.white,
              borderRadius: BorderRadius.circular(20),
              border: _controlBorder,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                const Icon(
                  MapIcons.zone,
                  size: 16,
                  color: HomeColors.accentDark,
                ),
                Flexible(
                  child: Text(
                    busy ? 'Recherche en cours…' : 'Rechercher dans cette zone',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.accentDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// « 12 biens dans la zone », annoncé au lecteur d'écran à chaque changement.
class const MapCountChip({super.key, required final String text})
    extends StatelessWidget {
  static String label(int total) => switch (total) {
    0 => 'Aucun bien dans la zone',
    1 => '1 bien dans la zone',
    _ => '$total biens dans la zone',
  };

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: MapLayout.countBottom,
      child: Center(
        child: Semantics(
          liveRegion: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: 28),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: HomeColors.white,
              borderRadius: BorderRadius.circular(14),
              border: _controlBorder,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w500,
                  color: HomeColors.text2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

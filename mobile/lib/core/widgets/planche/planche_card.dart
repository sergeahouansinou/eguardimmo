import 'package:flutter/material.dart';

import 'planche_frame.dart';
import 'planche_style.dart';
import 'planche_tappable.dart';

/// Carte `.card.flat` : fond blanc, filet --bx, rayon 14. `padding` vaut
/// 12/14 (`.card.bar`) ; passer `EdgeInsets.zero` pour une carte plate qui
/// porte ses propres lignes. Avec `onTap`, la carte entière est un bouton.
class const PlancheCard({
  super.key,
  required final Widget child,
  final EdgeInsetsGeometry padding = PlancheLayout.cardPadding,
  final VoidCallback? onTap,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget frame(bool pressed) => PlancheFrame(
      color: pressed ? PlancheColors.pressed : PlancheColors.white,
      padding: padding,
      child: child,
    );
    final tap = onTap;
    if (tap == null) return frame(false);
    return PlancheTappable(
      onTap: tap,
      minWidth: 0,
      fill: true,
      semanticLabel: semanticLabel,
      builder: (context, pressed) => frame(pressed),
    );
  }
}

import 'package:flutter/material.dart';

import 'planche_style.dart';

/// Cadre blanc à filet --bx et coins arrondis (rayon 14 par défaut). Le filet
/// prend de la place : le contenu ne le recouvre jamais.
class const PlancheFrame({
  super.key,
  required final Widget child,
  final double radius = PlancheLayout.cardRadius,
  Color? color,
  final EdgeInsetsGeometry? padding,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? PlancheColors.card;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: PlancheColors.box),
      ),
      child: child,
    );
  }
}

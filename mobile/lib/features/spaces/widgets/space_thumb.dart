import 'package:flutter/material.dart';

import 'space_style.dart';

/// Vignette d'un bien : dégradé de la maquette et pictogramme de maison, les
/// photos n'étant pas servies par l'API des espaces.
class const SpThumb({
  super.key,
  final double size = 72,
  final double radius = 10,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(
            begin: Alignment(-.3, -1),
            end: Alignment(.3, 1),
            colors: [HomeColors.thumbTop, HomeColors.thumbBottom],
          ),
        ),
        child: Icon(
          SpIcons.home,
          size: size * .4,
          color: const Color(0xFF5B8794),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../detail/detail_style.dart';
import '../home/home_style.dart';

/// Cinq étoiles pleines ou vides, annoncées d'un bloc au lecteur d'écran.
class const ReviewStars({
  super.key,
  required final double rating,
  final double size = 13,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final filled = rating.round().clamp(0, 5);
    return Semantics(
      label: '$filled sur 5',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 1,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= filled ? ReviewIcons.star : ReviewIcons.starEmpty,
              size: size,
              color: HomeColors.accent,
            ),
        ],
      ),
    );
  }
}

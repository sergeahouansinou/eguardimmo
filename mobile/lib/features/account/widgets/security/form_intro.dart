import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Carte d'en-tête des formulaires de sécurité : pastille de 56 px, titre et
/// texte centrés, séparée du bloc suivant par un filet (`.card` des planches
/// 44 et 45).
class const FormIntro({
  super.key,
  required final IconData icon,
  required final String title,
  required final String text,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 8,
            children: [
              PlancheCircleIcon(icon: icon, size: 56, glyph: 26),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: PlancheText.h,
                ),
              ),
              Text(text, textAlign: TextAlign.center, style: PlancheText.t2),
            ],
          ),
        ),
        const PlancheDivider(light: true),
      ],
    );
  }
}

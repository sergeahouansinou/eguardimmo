import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/planche/planche.dart';
import '../pro_colors.dart';

/// Pied `.cta` : bouton blanc « Devenir Pro » et rappel de l'essai gratuit.
class const ProCta({super.key, required final VoidCallback onPressed})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ProColors.deep,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          math.max(24, MediaQuery.paddingOf(context).bottom),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            PlancheTappable(
              onTap: onPressed,
              focusRadius: 24,
              semanticLabel: 'Devenir Pro',
              builder: (context, pressed) => Container(
                constraints: const BoxConstraints(minHeight: 40),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pressed
                      ? EgBrightness.pick(
                          const Color(0xFFEAF2F4),
                          EgTokens.darkBgMuted,
                        )
                      : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Text(
                        'Devenir Pro',
                        style: TextStyle(
                          fontSize: 15,
                          height: 20 / 15,
                          fontWeight: FontWeight.w700,
                          color: ProColors.deep,
                        ),
                      ),
                    ),
                    ExcludeSemantics(
                      child: Icon(
                        PlancheIcons.arrowRight,
                        size: 18,
                        color: ProColors.deep,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Text(
              'Essai gratuit de 15 jours · Réponse sous 24 à 48 h',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: Color(0xD9FFFFFF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

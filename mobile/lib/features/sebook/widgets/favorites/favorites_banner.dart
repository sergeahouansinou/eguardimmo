import 'package:flutter/material.dart';

import '../home/home_style.dart';
import '../public/public_style.dart';

/// Bandeau du nombre de biens sauvegardés (`.hb`), tous types confondus.
class const FavoritesBanner({super.key, required final int count})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = count == 0
        ? 'Aucun bien sauvegardé'
        : '$count ${count > 1 ? 'biens sauvegardés' : 'bien sauvegardé'}';
    return Semantics(
      container: true,
      label: text,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: const BoxDecoration(
          color: HomeColors.surface,
          border: Border(bottom: BorderSide(color: PublicColors.headerLine)),
        ),
        child: Row(
          spacing: 8,
          children: [
            const Icon(
              PublicIcons.heartFilled,
              size: 16,
              color: HomeColors.error,
            ),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  color: HomeColors.text2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

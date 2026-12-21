import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'ruled.dart';

/// Faits d'une fiche (libellé, valeur) dans un seul cadre fin, avec la marge
/// interne que `KeyValueRow` n'applique pas seul.
class const RuledFacts({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RuledGroup(
    children: [
      for (final child in children)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: child,
        ),
    ],
  );
}

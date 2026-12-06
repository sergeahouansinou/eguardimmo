import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'coming_soon.dart';
import 'ruled.dart';

/// Fonctions du profil pas encore proposées dans l'application : liste
/// discrète en pied d'écran, sans action factice.
class const ComingSoonCard({super.key, required final List<String> items})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: ComingSoon.title),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              bottom: AppSpacing.xxs,
            ),
            child: Text('· $item', style: style),
          ),
      ],
    );
  }
}

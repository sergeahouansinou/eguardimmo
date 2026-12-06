import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'ruled.dart';

/// Bloc titré d'un écran de détail : titre discret au-dessus d'un cadre
/// unique, filet entre les lignes clé-valeur.
class const SectionCard({
  super.key,
  required final String title,
  required final List<Widget> children,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title: title, trailing: trailing),
        RuledItem(
          position: RuledPosition.only,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            child: RuledColumn(children: children),
          ),
        ),
      ],
    );
  }
}

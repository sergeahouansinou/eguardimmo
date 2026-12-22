import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_spacing.dart';

/// Titre de section : texte puis filet qui court jusqu'au bord.
class const RegSectionTitle(
  final String title, {
  final Widget? trailing,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
    child: Row(
      spacing: AppSpacing.md,
      children: [
        Flexible(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
        ),
        Expanded(child: Divider(height: 1, color: context.palette.border)),
        if (trailing != null) Flexible(child: trailing!),
      ],
    ),
  );
}

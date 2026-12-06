import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import 'ruled.dart';

/// Carte de contenu. Dans un registre ([RuledItem]), elle devient une ligne
/// sans cadre. Avec [onTap], toute la carte est annoncée comme un bouton.
class const InfoCard({
  super.key,
  required final Widget child,
  final VoidCallback? onTap,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inRegister = RuledItem.isInside(context);
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md + AppSpacing.xxs,
      ),
      child: child,
    );
    final radius = inRegister ? BorderRadius.zero : AppRadius.card;
    final card = Material(
      color: inRegister ? Colors.transparent : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: inRegister ? BorderSide.none : BorderSide(color: p.border),
      ),
      child: onTap == null
          ? content
          : InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTapTarget,
                ),
                child: content,
              ),
            ),
    );
    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticLabel,
      child: card,
    );
  }
}

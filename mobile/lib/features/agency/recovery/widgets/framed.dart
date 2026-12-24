import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import 'recovery_icons.dart';
import 'recovery_style.dart';

const double boxRadius = 14;

/// Cadre fin de la planche : fond blanc, filet, coins arrondis.
class const FramedBox({
  super.key,
  required final Widget child,
  final EdgeInsetsGeometry padding = EdgeInsets.zero,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(boxRadius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(boxRadius - 1),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Lignes dans un cadre unique, séparées par un filet.
class const FramedRows({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FramedBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Titre de section suivi d'un filet qui court jusqu'au bord, ou d'une action.
class const SectionHead({
  super.key,
  required final String title,
  final Widget? trailing,
  final bool rule = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 26),
        child: Row(
          children: [
            Flexible(
              child: Semantics(
                header: true,
                child: Text(title, style: RecoveryText.strongSmall(context)),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: rule
                  ? Divider(height: 1, thickness: 1, color: p.border)
                  : const SizedBox.shrink(),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.md),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// État vide centré, sans cadre : pastille, titre, consigne.
class const EmptyPanel({
  super.key,
  required final String title,
  final String? message,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.huge,
      ),
      child: Semantics(
        container: true,
        child: Column(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.primarySoft,
                ),
                child: Icon(RecoveryIcons.house, size: 32, color: p.primary),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: RecoveryText.muted(context),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

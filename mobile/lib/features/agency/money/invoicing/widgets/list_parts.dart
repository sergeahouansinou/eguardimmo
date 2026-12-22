import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/status_pill.dart';
import 'invoicing_icons.dart';

/// Un chiffre clé de la bande d'en-tête d'une liste : libellé discret, valeur.
class const KpiCell({
  super.key,
  required final String label,
  required final String value,
  final PillTone? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelSmall),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tone?.color(p),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const KpiStrip({super.key, required final List<KpiCell> cells})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [for (final cell in cells) Expanded(child: cell)],
  );
}

/// Recherche d'une liste : champ plein, loupe à gauche.
class const ListSearchField({
  super.key,
  required final TextEditingController controller,
  required final String hint,
  required final String label,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: AppSpacing.control + AppSpacing.xxs,
      child: Semantics(
        textField: true,
        label: label,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          style: Theme.of(context).textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(
              InvoicingIcons.search,
              size: AppSpacing.icon - AppSpacing.xxs,
              color: p.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton icône d'en-tête avec pastille de nombre (filtres actifs).
class const BadgedIconButton({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback onPressed,
  final int badge = 0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final button = AppIconButton(
      icon: icon,
      tooltip: badge > 0 ? '$tooltip ($badge actifs)' : tooltip,
      color: p.link,
      onPressed: onPressed,
    );
    if (badge == 0) return button;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          top: AppSpacing.xxs,
          right: AppSpacing.xxs,
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              decoration: BoxDecoration(
                color: p.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$badge',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: p.onPrimary,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Liste vide : message centré, sans cadre.
class const EmptyNotice({
  super.key,
  required final IconData icon,
  required final String title,
  required final String message,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.primarySoft,
                ),
                child: Icon(icon, size: 32, color: p.primary),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Mention discrète précédée d'une icône d'information.
class const InfoNote({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xxs),
          child: ExcludeSemantics(
            child: Icon(InvoicingIcons.info, size: 14, color: p.textMuted),
          ),
        ),
        const SizedBox(width: AppSpacing.sm - AppSpacing.xxs),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}

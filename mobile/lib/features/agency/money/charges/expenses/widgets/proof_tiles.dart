import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_icon_button.dart';
import '../../../../../../core/widgets/dashed_frame.dart';
import 'expense_icons.dart';

/// Pièce jointe : celle qui est déjà au dossier (à ouvrir) ou celle qui
/// attend l'enregistrement (à retirer).
class const ProofFileTile({
  super.key,
  required final IconData icon,
  required final String title,
  final String? subtitle,
  final VoidCallback? onOpen,
  final VoidCallback? onRemove,
  final String removeTooltip = 'Retirer le fichier',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md - 2,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        spacing: AppSpacing.md - 2,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 20, color: p.onSuccessSoft)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) Text(subtitle!, style: theme.labelSmall),
              ],
            ),
          ),
          if (onRemove != null)
            AppIconButton(
              icon: ExpenseIcons.remove,
              tooltip: removeTooltip,
              onPressed: onRemove,
            )
          else if (onOpen != null)
            ExcludeSemantics(
              child: Icon(ExpenseIcons.view, size: 18, color: p.textSubtle),
            ),
        ],
      ),
    );
    return onOpen == null
        ? content
        : Semantics(
            button: true,
            label: 'Ouvrir $title',
            excludeSemantics: true,
            child: InkWell(onTap: onOpen, child: content),
          );
  }
}

/// Bouton à bord pointillé qui ouvre le choix d'un justificatif.
class const ProofAddButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: DashedFrame(
          color: p.primary,
          radius: 10,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md - 2,
            vertical: AppSpacing.md - 2,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTapTarget - 20,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Icon(ExpenseIcons.attach, size: 20, color: p.onPrimarySoft),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: p.onPrimarySoft),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

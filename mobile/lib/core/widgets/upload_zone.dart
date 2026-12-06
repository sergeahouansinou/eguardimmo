import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'action_row.dart';
import 'dashed_frame.dart';
import 'inline_message.dart';

class const UploadAction({
  required final String label,
  required final IconData icon,
  required final VoidCallback onPressed,
});

/// Zone de dépôt à bord pointillé : ce qu'on peut envoyer, les formats admis,
/// les façons d'ajouter, puis l'envoi en cours ou son échec.
class const UploadZone({
  super.key,
  required final String title,
  required final String hint,
  required final List<UploadAction> actions,
  final IconData icon = Icons.add_photo_alternate_outlined,
  final bool busy = false,
  final String busyLabel = 'Envoi en cours…',
  final String? error,
  final String? disabledReason,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final enabled = !busy && disabledReason == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        DashedFrame(
          color: busy ? p.link : p.borderStrong,
          fill: p.surface,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Column(
            spacing: AppSpacing.sm,
            children: [
              ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.primarySoft,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Icon(icon, size: 24, color: p.onPrimarySoft),
                  ),
                ),
              ),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge,
              ),
              Text(
                disabledReason ?? hint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
              ),
              if (busy)
                Semantics(
                  liveRegion: true,
                  label: busyLabel,
                  child: Column(
                    spacing: AppSpacing.xs,
                    children: [
                      Text(busyLabel, style: theme.textTheme.labelMedium),
                      SizedBox(
                        width: 160,
                        child: LinearProgressIndicator(
                          minHeight: 3,
                          borderRadius: BorderRadius.circular(2),
                          backgroundColor: p.surfaceMuted,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ActionRow(
                  alignment: WrapAlignment.center,
                  children: [
                    for (final action in actions)
                      TextButton.icon(
                        onPressed: enabled ? action.onPressed : null,
                        icon: Icon(action.icon, size: 18),
                        label: Text(action.label),
                      ),
                  ],
                ),
            ],
          ),
        ),
        if (error case final error?) InlineMessage(message: error),
      ],
    );
  }
}

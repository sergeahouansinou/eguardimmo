import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../models/agenda_conflicts.dart';

/// Feuille « Pourquoi ? » : les conflits trouvés et les règles qui les
/// produisent. Le serveur ne détecte rien : tout se calcule sur l'appareil.
class const ConflictSheet({super.key, required final ConflictReport report})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Semantics(
          header: true,
          child: Text('Pourquoi ?', style: theme.textTheme.titleLarge),
        ),
        Text(
          'Ces conflits sont repérés sur votre appareil, d’après les '
          'éléments affichés. Ils ne bloquent rien : à vous de décider.',
          style: muted,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Conflits repérés', style: theme.textTheme.titleSmall),
        for (final conflict in report.conflicts)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text:
                        '${conflict.kind.label} · '
                        '${Formatters.dateLong(conflict.day)}\n',
                    style: theme.textTheme.labelLarge,
                  ),
                  TextSpan(
                    text:
                        '« ${conflict.firstTitle} » et « ${conflict.secondTitle} »',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        Text('Règles de détection', style: theme.textTheme.titleSmall),
        for (final kind in ConflictKind.values)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${kind.label}. ',
                  style: theme.textTheme.labelLarge,
                ),
                TextSpan(text: kind.rule, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/feature_labels.dart';
import '../models/quota_usage.dart';

class const QuotaMeter({super.key, required final QuotaUsage usage})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final label = FeatureLabels.of(usage.feature);
    final used = FeatureLabels.quantity(usage.feature, usage.used);
    final limit = usage.limit;
    final summary = switch (limit) {
      null => '$used · illimité',
      0 => 'Non inclus dans votre formule',
      final max => '$used sur ${FeatureLabels.quantity(usage.feature, max)}',
    };
    final ratio = usage.ratio.clamp(0.0, 1.0);
    final fill = usage.ratio >= 1
        ? p.onDangerSoft
        : usage.ratio >= .8
        ? p.onWarningSoft
        : p.link;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Semantics(
        label: '$label : $summary',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(label, style: theme.textTheme.labelLarge),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Flexible(
                    child: Text(
                      summary,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              if (limit != null && limit > 0)
                ClipRRect(
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppRadius.pill),
                  ),
                  child: SizedBox(
                    height: 8,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(color: p.surfaceMuted),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: ratio,
                          child: ColoredBox(color: fill),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

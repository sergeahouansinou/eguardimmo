import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_radius.dart';
import '../../../../../../../core/theme/app_spacing.dart';

/// Choix exclusif en segments (planches « .seg ») : fond discret, segment
/// actif détaché avec filet.
class const RegSegments<T>({
  super.key,
  required final List<(T, String)> options,
  required final T? selected,
  required final ValueChanged<T> onChanged,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.surfaceMuted,
          borderRadius: AppRadius.field,
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Row(
            children: [
              for (final (value, label) in options)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: value == selected,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.sm - 2),
                      onTap: () => onChanged(value),
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.controlSm,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        alignment: Alignment.center,
                        decoration: value == selected
                            ? BoxDecoration(
                                color: p.surface,
                                border: Border.all(color: p.border),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm - 2,
                                ),
                              )
                            : null,
                        child: Text(
                          label,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: value == selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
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

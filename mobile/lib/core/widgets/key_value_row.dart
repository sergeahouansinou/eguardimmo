import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'status_pill.dart';

class const KeyValueRow({
  super.key,
  required final String label,
  required final String value,
  final bool emphasized = false,
  final PillTone? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w400,
      color: context.palette.textMuted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: MergeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(label, style: muted)),
              const SizedBox(width: AppSpacing.md),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.6,
                ),
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: emphasized
                      ? theme.textTheme.titleMedium
                      : theme.textTheme.labelMedium?.copyWith(
                          color: tone?.color(context.palette),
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

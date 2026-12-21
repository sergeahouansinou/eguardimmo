import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';

class const SheetOption<T>({
  required final T value,
  required final String label,
  final String? detail,
}) {}

/// Choix unique dans une courte liste (types de pièces, par exemple).
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetOption<T>> options,
  T? selected,
}) => showAppSheet<T>(
  context,
  builder: (sheetContext) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: Theme.of(sheetContext).textTheme.titleLarge),
      ),
      const SizedBox(height: AppSpacing.md),
      for (final option in options)
        _Tile<T>(
          option: option,
          selected: option.value == selected,
          onTap: () => Navigator.of(sheetContext).pop(option.value),
        ),
    ],
  ),
);

class const _Tile<T>({
  required final SheetOption<T> option,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.control),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(option.label, style: theme.textTheme.bodyLarge),
                      if (option.detail case final detail?)
                        Text(
                          detail,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(
                    Icons.check_rounded,
                    size: AppSpacing.icon,
                    color: p.link,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

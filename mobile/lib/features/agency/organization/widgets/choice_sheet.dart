import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';

class const ChoiceOption<T>({
  required final T value,
  required final String label,
});

/// Feuille de choix unique : renvoie la valeur touchée, null si fermée.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<ChoiceOption<T>> options,
  required T selected,
  String? intro,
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
      if (intro != null) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(
          intro,
          style: Theme.of(sheetContext).textTheme.bodyMedium
              ?.copyWith(color: sheetContext.palette.textMuted),
        ),
      ],
      const SizedBox(height: AppSpacing.md),
      for (final option in options)
        _ChoiceRow<T>(
          option: option,
          selected: option.value == selected,
          onTap: () => Navigator.of(sheetContext).pop(option.value),
        ),
    ],
  ),
);

class const _ChoiceRow<T>({
  required final ChoiceOption<T> option,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Text(
                    option.label,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w600 : null,
                    ),
                  ),
                ),
              ),
              if (selected)
                ExcludeSemantics(
                  child: Icon(
                    Icons.check_rounded,
                    color: p.link,
                    size: AppSpacing.icon,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

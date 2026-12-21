import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_choice_chip.dart';
import '../widgets/app_sheet.dart';
import 'list_display_controller.dart';

/// Feuille « Affichage » d'une liste : mode (liste, compact, cartes), tri
/// et sens, filtres. Chaque choix s'applique et s'enregistre aussitôt.
Future<void> showDisplaySheet<T>(
  BuildContext context,
  ListDisplayController<T> controller,
) => showAppSheet<void>(
  context,
  builder: (_) => DisplaySheet<T>(controller: controller),
);

class const DisplaySheet<T>({
  super.key,
  required final ListDisplayController<T> controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final spec = controller.spec;
        final options = controller.options;
        final theme = Theme.of(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('Affichage', style: theme.textTheme.titleLarge),
            ),
            if (spec.modes.length > 1) ...[
              const _Label('Présentation'),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final mode in spec.modes)
                    AppChoiceChip(
                      label: mode.label,
                      selected: options.mode == mode,
                      onSelected: () => controller.setMode(mode),
                    ),
                ],
              ),
            ],
            _Label('Trier par'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final sort in spec.sorts)
                  AppChoiceChip(
                    label: sort.label,
                    selected: options.sortId == sort.id,
                    onSelected: () => controller.setSort(sort.id),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: controller.toggleOrder,
                child: Text(
                  options.ascending
                      ? spec.sortOf(options.sortId).ascendingLabel
                      : spec.sortOf(options.sortId).descendingLabel,
                ),
              ),
            ),
            for (final filter in spec.filters) ...[
              _Label(filter.label),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  AppChoiceChip(
                    label: 'Tous',
                    selected: !options.filters.containsKey(filter.id),
                    onSelected: () => controller.setFilter(filter.id, null),
                  ),
                  for (final choice in filter.choices)
                    AppChoiceChip(
                      label: choice.label,
                      selected: options.filters[filter.id] == choice.value,
                      onSelected: () =>
                          controller.setFilter(filter.id, choice.value),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                TextButton(
                  onPressed: controller.isCustomized ? controller.reset : null,
                  child: Text(
                    'Réinitialiser',
                    style: TextStyle(
                      color: controller.isCustomized
                          ? null
                          : context.palette.textSubtle,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Terminé'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class const _Label(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.sm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(color: context.palette.textMuted),
    ),
  );
}

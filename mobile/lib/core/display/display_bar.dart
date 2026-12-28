import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'display_sheet.dart';
import 'list_display_controller.dart';

/// Barre au-dessus d'une liste : recherche à gauche, bouton « Affichage »
/// à droite (avec le nombre de réglages modifiés), résumé des filtres actifs.
class const DisplayBar<T>({
  super.key,
  required final ListDisplayController<T> controller,
  final int? shown,
  final int? total,
  final Widget? trailing,
}) extends StatefulWidget {
  @override
  State<DisplayBar<T>> createState() => _DisplayBarState<T>();
}

class _DisplayBarState<T>() extends State<DisplayBar<T>> {
  late final TextEditingController _query = TextEditingController(
    text: widget.controller.options.query,
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final spec = controller.spec;
    final p = context.palette;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final options = controller.options;
        final active = spec.activeCount(options);
        final summary = [
          for (final filter in spec.filters)
            if (options.filters[filter.id] case final value?)
              filter.choices.firstWhere((c) => c.value == value).label,
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            AppSpacing.md,
            AppSpacing.screenGutter,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (spec.searchText != null)
                    Expanded(
                      child: SizedBox(
                        height: AppSpacing.control,
                        child: TextField(
                          controller: _query,
                          onChanged: controller.setQuery,
                          textInputAction: TextInputAction.search,
                          style: theme.textTheme.bodyMedium,
                          decoration: InputDecoration(
                            hintText: spec.searchHint,
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: AppSpacing.icon,
                            ),
                            suffixIcon: options.query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Effacer la recherche',
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: AppSpacing.icon,
                                    ),
                                    onPressed: () {
                                      _query.clear();
                                      controller.setQuery('');
                                    },
                                  ),
                          ),
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(width: AppSpacing.sm),
                  widget.trailing ??
                      TextButton.icon(
                        onPressed: () => showDisplaySheet(context, controller),
                        icon: Icon(
                          Icons.tune_rounded,
                          size: AppSpacing.icon,
                          color: p.link,
                        ),
                        label: Text(
                          active == 0 ? 'Affichage' : 'Affichage · $active',
                        ),
                      ),
                ],
              ),
              if (summary.isNotEmpty ||
                  (widget.shown != null &&
                      widget.total != null &&
                      widget.shown != widget.total))
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          [
                            if (widget.shown != null &&
                                widget.total != null &&
                                widget.shown != widget.total)
                              '${widget.shown} sur ${widget.total}',
                            ...summary,
                          ].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.textMuted,
                          ),
                        ),
                      ),
                      if (options.filters.isNotEmpty ||
                          options.query.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            _query.clear();
                            controller.clearFilters();
                          },
                          child: const Text('Tout effacer'),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

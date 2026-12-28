import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../forms/select_field.dart';

/// Choix multiple : la feuille signale chaque case cochée ou décochée par
/// [onToggle], titre et recherche restant en place.
Future<void> showMultiSelectSheet<T>(
  BuildContext context, {
  required String title,
  required List<SelectOption<T>> options,
  required Set<T> selected,
  required ValueChanged<T> onToggle,
  int searchFrom = 8,
  String doneLabel = 'Terminer',
  String? emptyLabel = 'Aucun résultat.',
}) => showAppSheet<void>(
  context,
  pinnedHeader: true,
  builder: (_) => _MultiSelectSheet<T>(
    title: title,
    options: options,
    selected: selected,
    onToggle: onToggle,
    searchable: options.length >= searchFrom,
    doneLabel: doneLabel,
    emptyLabel: emptyLabel,
  ),
);

class const _MultiSelectSheet<T>({
  required final String title,
  required final List<SelectOption<T>> options,
  required final Set<T> selected,
  required final ValueChanged<T> onToggle,
  required final bool searchable,
  required final String doneLabel,
  required final String? emptyLabel,
}) extends StatefulWidget {
  @override
  State<_MultiSelectSheet<T>> createState() => _MultiSelectSheetState<T>();
}

class _MultiSelectSheetState<T>() extends State<_MultiSelectSheet<T>> {
  late final Set<T> _selected = {...widget.selected};
  String _query = '';

  void _toggle(T value) {
    setState(() {
      if (!_selected.remove(value)) _selected.add(value);
    });
    widget.onToggle(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final terms = ListDisplaySpec.fold(_query.trim());
    final shown = [
      for (final option in widget.options)
        if (terms.isEmpty || ListDisplaySpec.fold(option.label).contains(terms))
          option,
    ];
    return PinnedSheetBody(
      header: [
        Semantics(
          header: true,
          child: Text(widget.title, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        if (widget.searchable) ...[
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Rechercher',
              prefixIcon: Icon(Icons.search_rounded, size: AppSpacing.icon),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
      footer: [
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: widget.doneLabel,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      children: [
        if (widget.emptyLabel case final empty? when shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              empty,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          ),
        for (final option in shown)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(option.label, style: theme.textTheme.bodyLarge),
            value: _selected.contains(option.value),
            onChanged: (_) => _toggle(option.value),
          ),
      ],
    );
  }
}

class const MultiSelectField<T>({
  super.key,
  required final String label,
  required final List<SelectOption<T>> options,
  required final Set<T> selected,
  required final ValueChanged<T> onToggle,
  final String placeholder = 'Choisir',
  final String? errorText,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final chosen = [
      for (final option in options)
        if (selected.contains(option.value)) option.label,
    ].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        Semantics(
          button: true,
          label: '$label : ${chosen.isEmpty ? placeholder : chosen}',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: AppRadius.field,
            onTap: () => showMultiSelectSheet<T>(
              context,
              title: label,
              options: options,
              selected: selected,
              onToggle: onToggle,
            ),
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                suffixIcon: const Icon(Icons.expand_more_rounded),
              ),
              child: Text(
                chosen.isEmpty ? placeholder : chosen,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: chosen.isEmpty ? p.textSubtle : p.text,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

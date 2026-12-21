import 'package:flutter/material.dart';

import '../../../core/display/list_display_options.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';

class const SelectOption<T>({
  required final T value,
  required final String label,
  final String? hint,
}) {}

/// Feuille de choix unique avec recherche au-delà de [searchFrom] options.
/// Renvoie l'option retenue ; [SelectOption] nulle si l'utilisateur ferme.
Future<SelectOption<T>?> showSelectSheet<T>(
  BuildContext context, {
  required String title,
  required List<SelectOption<T>> options,
  T? selected,
  int searchFrom = 8,
}) => showAppSheet<SelectOption<T>>(
  context,
  builder: (sheetContext) => _SelectSheet<T>(
    title: title,
    options: options,
    selected: selected,
    searchable: options.length >= searchFrom,
  ),
);

class const _SelectSheet<T>({
  required final String title,
  required final List<SelectOption<T>> options,
  required final T? selected,
  required final bool searchable,
}) extends StatefulWidget {
  @override
  State<_SelectSheet<T>> createState() => _SelectSheetState<T>();
}

class _SelectSheetState<T>() extends State<_SelectSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final terms = ListDisplaySpec.fold(_query.trim());
    final shown = [
      for (final option in widget.options)
        if (terms.isEmpty ||
            ListDisplaySpec.fold('${option.label} ${option.hint ?? ''}')
                .contains(terms))
          option,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Aucun résultat.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
            ),
          ),
        for (final option in shown)
          InkWell(
            onTap: () => Navigator.of(context).pop(option),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.control),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(option.label, style: theme.textTheme.bodyLarge),
                        if (option.hint case final hint?)
                          Text(
                            hint,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: p.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (option.value == widget.selected)
                    Icon(Icons.check_rounded, color: p.primary),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Champ à choix unique : libellé au-dessus, valeur dans un cadre, feuille de
/// choix au toucher.
class const SelectField<T>({
  super.key,
  required final String label,
  required final List<SelectOption<T>> options,
  required final T? value,
  required final ValueChanged<T?> onChanged,
  final String placeholder = 'Choisir',
  final String? errorText,
  final bool clearable = false,
  final int searchFrom = 8,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final current = [
      for (final option in options)
        if (option.value == value) option,
    ].firstOrNull;
    Future<void> open() async {
      final picked = await showSelectSheet<T>(
        context,
        title: label,
        options: options,
        selected: value,
        searchFrom: searchFrom,
      );
      if (picked != null) onChanged(picked.value);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          button: true,
          label: '$label : ${current?.label ?? placeholder}',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: AppRadius.field,
            onTap: options.isEmpty ? null : open,
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                suffixIcon: clearable && current != null
                    ? IconButton(
                        tooltip: 'Effacer',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => onChanged(null),
                      )
                    : const Icon(Icons.expand_more_rounded),
              ),
              child: Text(
                current?.label ?? placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: current == null ? p.textSubtle : p.text,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

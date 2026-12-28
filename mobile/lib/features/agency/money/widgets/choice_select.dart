import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_radius.dart';
import '../../forms/select_field.dart';

/// Sélecteur sans libellé propre, pour les champs déjà intitulés par leur
/// groupe. [onChanged] nul : valeur en lecture seule.
class const ChoiceSelect<T>({
  super.key,
  required final String label,
  required final List<(T, String)> options,
  required final T? value,
  required final ValueChanged<T>? onChanged,
  final String placeholder = 'Choisir',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final current = options.where((option) => option.$1 == value).firstOrNull;
    final enabled = onChanged != null && options.isNotEmpty;
    Future<void> open() async {
      final picked = await showSelectSheet<T>(
        context,
        title: label,
        options: [
          for (final (value, text) in options)
            SelectOption(value: value, label: text),
        ],
        selected: value,
      );
      if (picked != null) onChanged!(picked.value);
    }

    return Semantics(
      button: true,
      enabled: enabled,
      label: '$label : ${current?.$2 ?? placeholder}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: AppRadius.field,
        onTap: enabled ? open : null,
        child: InputDecorator(
          decoration: const InputDecoration(
            isDense: true,
            suffixIcon: Icon(Icons.expand_more_rounded),
          ),
          child: Text(
            current?.$2 ?? placeholder,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: current == null ? p.textSubtle : p.text,
            ),
          ),
        ),
      ),
    );
  }
}

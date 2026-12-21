import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../widgets/date_field.dart';

/// Champ qui ouvre un choix : même aspect qu'un champ de saisie.
class const PickerField({
  super.key,
  required final String label,
  required final String placeholder,
  required final VoidCallback onTap,
  final String? value,
  final String? errorText,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          button: true,
          label: '$label : ${value ?? placeholder}',
          child: InkWell(
            onTap: onTap,
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                suffixIcon: const Icon(Icons.expand_more_rounded, size: 20),
              ),
              child: Text(
                value ?? placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: value == null ? context.palette.textSubtle : null,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Date facultative : le sélecteur du système et un bouton pour la retirer.
class const OptionalDateField({
  super.key,
  required final String label,
  required final DateTime? value,
  required final ValueChanged<DateTime?> onChanged,
  final String? errorText,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DateField(
        label: label,
        value: value,
        placeholder: 'Aucune date',
        errorText: errorText,
        onChanged: onChanged,
      ),
      if (value != null)
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: 'Retirer la date',
            style: AppButtonStyle.ghost,
            onPressed: () => onChanged(null),
          ),
        ),
    ],
  );
}

/// Choix unique dans une feuille ; renvoie la valeur choisie.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<(String label, T value)> choices,
  T? selected,
}) => showAppSheet<T>(
  context,
  builder: (sheetContext) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: Theme.of(sheetContext).textTheme.titleLarge),
      ),
      const SizedBox(height: AppSpacing.md),
      for (final (label, value) in choices)
        CompactRow(
          title: label,
          trailing: value == selected ? 'Choisi' : null,
          onTap: () => Navigator.of(sheetContext).pop(value),
        ),
    ],
  ),
);

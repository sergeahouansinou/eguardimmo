import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/date_wheel.dart';
import '../../forms/select_field.dart';

/// Libellé au-dessus d'un bouton qui ouvre un sélecteur ; [onClear] ajoute
/// une action « Effacer » pour un champ facultatif.
class const PickerField({
  super.key,
  required final String label,
  required final String value,
  required final VoidCallback onPressed,
  final VoidCallback? onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppButton(
              label: value,
              style: AppButtonStyle.outline,
              onPressed: onPressed,
            ),
            if (onClear != null)
              AppButton(
                label: 'Effacer',
                style: AppButtonStyle.ghost,
                onPressed: onClear,
              ),
          ],
        ),
      ],
    );
  }
}

/// Erreurs du serveur pour un champ (clé exacte ou clé imbriquée), affichées
/// sous le champ : le serveur fait foi.
class const ServerFieldError({
  super.key,
  required final Map<String, List<String>> errors,
  required final String field,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final messages = [
      for (final entry in errors.entries)
        if (entry.key == field || entry.key.startsWith('$field.'))
          ...entry.value,
    ];
    if (messages.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Semantics(
        liveRegion: true,
        child: Text(
          messages.join(' '),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.palette.onDangerSoft),
        ),
      ),
    );
  }
}

Future<DateTime?> pickDay(
  BuildContext context, {
  required DateTime initial,
  DateTime? first,
}) {
  final start = first ?? DateTime(2000);
  return showWheelDate(
    context: context,
    initialDate: initial.isBefore(start) ? start : initial,
    firstDate: start,
    lastDate: DateTime(2100),
  );
}

Future<String?> pickTime(BuildContext context, {String? initial}) async {
  final parts = (initial ?? '09:00').split(':');
  final picked = await showWheelTime(
    context: context,
    initialTime: TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    ),
  );
  if (picked == null) return null;
  return '${picked.hour.toString().padLeft(2, '0')}:'
      '${picked.minute.toString().padLeft(2, '0')}';
}

String dayText(DateTime day) => Formatters.dateLong(day);

/// Résultat d'un choix, qui distingue « Aucun » (valeur nulle) d'une feuille
/// fermée sans choix (résultat absent).
class const Chosen<T>(final T? value) {}

class const ChoiceOption<T>({
  required final T? value,
  required final String label,
}) {}

Future<Chosen<T>?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<ChoiceOption<T>> options,
  T? selected,
  int searchFrom = 8,
}) async {
  final picked = await showSelectSheet<T?>(
    context,
    title: title,
    selected: selected,
    searchFrom: searchFrom,
    options: [
      for (final option in options)
        SelectOption<T?>(value: option.value, label: option.label),
    ],
  );
  return picked == null ? null : Chosen<T>(picked.value);
}

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/register_row.dart';
import '../models/mandate_options.dart';
import 'form_fields.dart';

class const PickerField({
  super.key,
  required final String label,
  required final String? value,
  required final String placeholder,
  required final VoidCallback onTap,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: AppSpacing.sm),
      AppButton(
        label: value ?? placeholder,
        style: AppButtonStyle.outline,
        expanded: true,
        onPressed: onTap,
      ),
      FieldError(message: error),
    ],
  );
}

class const SelectedUnits({
  super.key,
  required final List<UnitOption> units,
  required final VoidCallback onAdd,
  required final ValueChanged<UnitOption> onRemove,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Biens confiés', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: AppSpacing.sm),
      for (final unit in units)
        Row(
          children: [
            Expanded(child: RegisterRow(title: unit.label)),
            AppIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Retirer ${unit.label}',
              color: context.palette.textMuted,
              onPressed: () => onRemove(unit),
            ),
          ],
        ),
      AppButton(
        label: 'Ajouter un bien',
        style: AppButtonStyle.outline,
        expanded: true,
        onPressed: onAdd,
      ),
      FieldError(message: error),
    ],
  );
}

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';

class const FieldLabel(
  final String text, {
  super.key,
  final bool optional = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text.rich(
        TextSpan(
          text: text,
          style: theme.textTheme.labelLarge,
          children: [
            if (optional)
              TextSpan(
                text: ' (facultatif)',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.palette.textMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Champ de saisie libre : libellé au-dessus, erreur du serveur ou de la
/// validation locale dessous.
class const LabeledTextField({
  super.key,
  required final String label,
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
  final String placeholder = '',
  final String? error,
  final bool optional = false,
  final TextInputType? keyboardType,
  final int? maxLength,
  final bool enabled = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FieldLabel(label, optional: optional),
      TextField(
        controller: controller,
        onChanged: onChanged,
        enabled: enabled,
        keyboardType: keyboardType,
        maxLength: maxLength,
        buildCounter: (
          _, {
          required currentLength,
          required isFocused,
          required maxLength,
        }) => null,
        decoration: InputDecoration(hintText: placeholder, errorText: error),
      ),
    ],
  );
}

/// Champ qui ouvre une feuille ou un sélecteur de date : la valeur choisie
/// s'affiche, une croix la retire quand le champ est facultatif.
class const SelectField({
  super.key,
  required final String label,
  required final String placeholder,
  required final VoidCallback? onTap,
  final String? value,
  final String? error,
  final bool optional = false,
  final VoidCallback? onClear,
  final IconData icon = Icons.expand_more_rounded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final clearable = value != null && onClear != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, optional: optional),
        Semantics(
          button: true,
          label: '$label : ${value ?? placeholder}',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: error,
                enabled: onTap != null,
                suffixIcon: clearable
                    ? IconButton(
                        tooltip: 'Retirer',
                        icon: const Icon(
                          Icons.close_rounded,
                          size: AppSpacing.icon,
                        ),
                        onPressed: onClear,
                      )
                    : Icon(icon, size: AppSpacing.icon, color: p.textMuted),
              ),
              child: Text(
                value ?? placeholder,
                style: value == null
                    ? theme.textTheme.bodyMedium?.copyWith(color: p.textSubtle)
                    : theme.textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

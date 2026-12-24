import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import 'expense_icons.dart';

class const ExpenseSearchField({
  super.key,
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.md),
          ExcludeSemantics(
            child: Icon(ExpenseIcons.search, size: 18, color: p.textSubtle),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: SizedBox(
              height: AppSpacing.control,
              child: Semantics(
                label: 'Rechercher une dépense',
                textField: true,
                excludeSemantics: true,
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  textInputAction: TextInputAction.search,
                  style: theme.bodyLarge,
                  decoration: InputDecoration(
                    hintText: 'Rechercher une dépense…',
                    hintStyle: theme.bodyLarge?.copyWith(color: p.textSubtle),
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

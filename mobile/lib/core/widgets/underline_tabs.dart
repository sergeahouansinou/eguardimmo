import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';

/// Onglets texte soulignés, posés sous la barre d'app (même couleur).
class const UnderlineTabs({
  super.key,
  required final List<String> labels,
  required final int selectedIndex,
  required final ValueChanged<int> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: p.navBackground,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenGutter,
        ),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Semantics(
                button: true,
                selected: i == selectedIndex,
                child: InkWell(
                  onTap: () => onChanged(i),
                  child: Container(
                    height: AppSpacing.control,
                    margin: EdgeInsets.only(
                      right: i == labels.length - 1 ? 0 : AppSpacing.lg,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 2,
                          color: i == selectedIndex
                              ? p.primary
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      labels[i],
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: i == selectedIndex ? p.text : p.textMuted,
                        fontWeight: i == selectedIndex
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

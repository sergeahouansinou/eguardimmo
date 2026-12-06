import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';

/// Bouton icône nu : ni fond ni bordure. L'info-bulle porte aussi le libellé
/// d'accessibilité.
class const AppIconButton({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback? onPressed,
  final IconData? selectedIcon,
  final bool? selected,
  final bool onNavigation = false,
  final Color? color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final foreground = color ?? (onNavigation ? p.navText : p.text);
    final button = IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      isSelected: selected,
      iconSize: AppSpacing.icon,
      icon: Icon(icon),
      selectedIcon: Icon(selectedIcon ?? icon, color: p.link),
      style: IconButton.styleFrom(
        foregroundColor: foreground,
        backgroundColor: Colors.transparent,
        minimumSize: const Size.square(AppSpacing.iconButton),
        maximumSize: const Size.square(AppSpacing.iconButton),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const RoundedRectangleBorder(),
        side: BorderSide.none,
      ).copyWith(overlayColor: WidgetStateProperty.all(Colors.transparent)),
    );
    return selected == null
        ? button
        : Semantics(toggled: selected, container: true, child: button);
  }
}

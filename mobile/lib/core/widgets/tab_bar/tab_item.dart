import 'package:flutter/widgets.dart';

class const TabItem({
  required final IconData icon,
  required final IconData activeIcon,
  required final String label,
}) {
  @override
  bool operator ==(Object other) =>
      other is TabItem &&
      other.icon == icon &&
      other.activeIcon == activeIcon &&
      other.label == label;

  @override
  int get hashCode => Object.hash(icon, activeIcon, label);
}

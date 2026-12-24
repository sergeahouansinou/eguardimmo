import 'package:flutter/material.dart';

import 'ag_badge.dart';
import 'ag_style.dart';

/// Pastille d'icône des cartes (`.ico`) : 28 px, coin 9, fond teinté selon la
/// tonalité ; [bare] pose l'icône seule sur 24 px, comme dans les registres.
class const AgIconChip({
  super.key,
  required final IconData icon,
  final AgTone tone = AgTone.info,
  final bool bare = false,
  final double size = 16,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (background, color) = switch (tone) {
      AgTone.warn => (AgC.warnTint, AgC.warn),
      AgTone.error => (AgC.errorTint, AgC.error),
      AgTone.ok => (AgC.okTint, AgC.ok),
      AgTone.neutral => (AgC.surface, AgC.muted),
      _ => (AgC.accentTint, AgC.accentDark),
    };
    if (bare) {
      return SizedBox.square(
        dimension: 24,
        child: Icon(icon, size: 20, color: color),
      );
    }
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(icon, size: size, color: color),
    );
  }
}

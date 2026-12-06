import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

enum PillTone() {
  neutral,
  info,
  success,
  warning,
  danger;

  Color color(AppPalette p) => switch (this) {
    neutral => p.textMuted,
    info => p.link,
    success => p.onSuccessSoft,
    warning => p.onWarningSoft,
    danger => p.onDangerSoft,
  };
}

/// Statut en texte coloré, sans pastille (langage « Registre »).
class const StatusPill({
  super.key,
  required final String label,
  final PillTone tone = PillTone.neutral,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final foreground = tone.color(p);
    return Text(
      label,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
    );
  }
}

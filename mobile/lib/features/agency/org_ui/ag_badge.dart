import 'package:flutter/material.dart';

import 'ag_style.dart';

enum AgTone() {
  ok,
  error,
  warn,
  info,
  neutral,
  accent;

  Color get color => switch (this) {
    ok => AgC.ok,
    error => AgC.error,
    warn => AgC.warn,
    info => AgC.accentDark,
    neutral => AgC.muted,
    accent => AgC.accent,
  };
}

/// Statut en texte coloré, sans pastille (`.bd`).
class const AgBadge({
  super.key,
  required final String label,
  final AgTone tone = AgTone.neutral,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      color: tone.color,
    ),
  );
}

/// Suite de statuts séparés par « · ».
class const AgBadges({super.key, required final List<AgBadge> badges})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < badges.length; i++) ...[
          if (i > 0)
            Text(
              '·',
              style: TextStyle(color: AgC.chevron, height: 16 / 12),
            ),
          badges[i],
        ],
      ],
    );
  }
}

/// Statut qui se réduit plutôt que de déborder, à poser dans une rangée
/// (texte agrandi, écran étroit).
class const AgBadgeSlot({
  super.key,
  required final AgBadge badge,
  final double maxWidth = 110,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: badge,
    ),
  );
}

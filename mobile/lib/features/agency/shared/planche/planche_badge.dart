import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import 'planche_style.dart';

/// Teintes de la maquette : `ok`, `wa`, `er`, `in`, `gr` (classes `.bd`,
/// `.ico`, `.circ`, `.chip`).
enum PlancheTone() {
  ok,
  warning,
  danger,
  info,
  neutral;

  Color get foreground => switch (this) {
    ok => PlancheColors.okDark,
    warning => PlancheColors.warnDark,
    danger => PlancheColors.error,
    info => PlancheColors.accentDark,
    neutral => PlancheColors.muted,
  };

  Color get tint => switch (this) {
    ok => PlancheColors.okTint,
    warning => PlancheColors.warnTint,
    danger => PlancheColors.errorTint,
    info => PlancheColors.accentTint,
    neutral => PlancheColors.surface,
  };

  Color get iconColor => switch (this) {
    ok || info => PlancheColors.accentDark,
    warning => PlancheColors.warnDark,
    danger => PlancheColors.error,
    neutral => PlancheColors.muted,
  };
}

/// Statut en texte coloré (`.bd`) : 12/16 gras, sans pastille. Sur une photo
/// ([onImage]) il prend le fond blanc de `.pc .bd`.
class const PlancheBadge({
  super.key,
  required final String label,
  final PlancheTone tone = PlancheTone.neutral,
  final IconData? icon,
  final bool onImage = false,
  final Color? color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color =
        this.color ??
        (onImage && tone == PlancheTone.neutral
            ? PlancheColors.text
            : tone.foreground);
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        if (icon != null) Icon(icon, size: 13, color: color),
        Flexible(child: text),
      ],
    );
    if (!onImage) return content;
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: EgBrightness.pick(
          const Color(0xF2FFFFFF),
          const Color(0xF21F1F1F),
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: content,
    );
  }
}

/// Plusieurs statuts à la suite, séparés par « · » comme `.bd+.bd::before`.
class const PlancheBadgeRow({
  super.key,
  required final List<PlancheBadge> badges,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 6,
      children: [
        Flexible(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 2,
            children: [
              for (var i = 0; i < badges.length; i++) ...[
                if (i > 0) const _Dot(),
                badges[i],
              ],
            ],
          ),
        ),
        if (trailing != null) Expanded(child: trailing!),
      ],
    );
  }
}

class const _Dot() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(
      '·',
      style: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: PlancheColors.chevron,
      ),
    ),
  );
}

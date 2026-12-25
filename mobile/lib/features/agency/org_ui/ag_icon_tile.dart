import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'ag_badge.dart';
import 'ag_style.dart';

/// Icône de ligne sans fond (`.ico`) : [size] px de côté, glyphe de 22 px,
/// teinté selon la tonalité.
class const AgIconTile({
  super.key,
  required final IconData icon,
  final AgTone tone = AgTone.info,
  final double size = 40,
  final double glyph = 22,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      AgTone.error => AgC.error,
      AgTone.warn => AgC.warn,
      AgTone.neutral => AgC.muted,
      _ => AgC.accentDark,
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Icon(icon, size: glyph, color: color),
      ),
    );
  }
}

/// Initiales dans un rond de 32 px à liseré teal (`.av.sm`).
class const AgInitials({super.key, required final String name})
    extends StatelessWidget {
  static String of(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    final last = words.length > 2 ? words.sublist(words.length - 2) : words;
    return last.map((word) => word.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AgC.card,
          shape: BoxShape.circle,
          border: Border.all(
            color: EgBrightness.pick(
              const Color(0xFFBFD8DF),
              EgTokens.darkBorderToggle,
            ),
            width: 1.5,
          ),
        ),
        child: Text(
          of(name),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AgC.accentDark,
          ),
        ),
      ),
    );
  }
}

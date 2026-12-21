import 'package:flutter/material.dart';

import '../../theme/app_palette.dart';

/// Teintes de la barre d'onglets : encre, accent et verre, clair et sombre.
class const TabBarColors({
  required final Color ink,
  required final Color inkMuted,
  required final Color primaryInk,
  required final Color glass,
  required final Color glassLine,
  required final Color glassPill,
  required final Color glassLens,
}) {
  factory TabBarColors.of(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return TabBarColors(
      ink: palette.text,
      inkMuted: palette.textMuted,
      primaryInk: palette.navActive,
      glass: dark ? const Color(0xCC1E1E20) : const Color(0xC7FFFFFF),
      glassLine: dark ? const Color(0x1AFFFFFF) : const Color(0x14113243),
      glassPill: dark ? const Color(0xFF0A0A0A) : const Color(0x14113243),
      glassLens: dark ? const Color(0x14FFFFFF) : const Color(0x80FFFFFF),
    );
  }
}

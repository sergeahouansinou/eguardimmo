import 'package:flutter/widgets.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_glyph.dart';
import '../models/movement_kind.dart';
import '../models/stock_category.dart';

abstract final class StockIcons() {
  static const _font = 'AuthIcons';

  static const alert = IconData(0xf660, fontFamily: _font);
  static const building = IconData(0xf8b5, fontFamily: _font);
  static const arrow = IconData(0xf50a, fontFamily: _font);
  static const person = IconData(0xf47d, fontFamily: _font);
  static const calendar = IconData(0xf4be, fontFamily: _font);
  static const edit = IconData(0xf37e, fontFamily: _font);
  static const power = IconData(0xf736, fontFamily: _font);
  static const powerOn = IconData(0xf76f, fontFamily: _font);
  static const done = IconData(0xf3fe, fontFamily: _font);
  static const journal = IconData(0xf50b, fontFamily: _font);
  static const copy = IconData(0xf634, fontFamily: _font);
  static const toMaximum = IconData(0xf366, fontFamily: _font);

  static IconData kind(MovementKind kind) => switch (kind) {
    MovementKind.entry => const IconData(0xf4eb, fontFamily: _font),
    MovementKind.exit => const IconData(0xf526, fontFamily: _font),
    MovementKind.adjust => const IconData(0xf7dc, fontFamily: _font),
    MovementKind.transfer => const IconData(0xf50b, fontFamily: _font),
    MovementKind.loss => const IconData(0xf405, fontFamily: _font),
    MovementKind.returned => const IconData(0xf517, fontFamily: _font),
  };
}

/// Pictogramme d'une catégorie : glyphe eGuardImmo (cuisine, bureau, autre) ou
/// icône de la police d'icônes.
class const StockCategoryIcon(
  final StockCategory category, {
  super.key,
  final double size = 20,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color =>
      _color ??
      EgBrightness.pick(const Color(0xFF145A6B), EgTokens.darkActionOnSubtle);

  @override
  Widget build(BuildContext context) {
    final glyph = switch (category) {
      StockCategory.kitchen => AgGlyphs.kitchen,
      StockCategory.office => AgGlyphs.works,
      StockCategory.other => AgGlyphs.box,
      _ => null,
    };
    if (glyph != null) return AgGlyph(glyph, size: size, color: color);
    final data = switch (category) {
      StockCategory.cleaning => const IconData(0xf7e8, fontFamily: 'AuthIcons'),
      StockCategory.linen => const IconData(0xf588, fontFamily: 'AuthIcons'),
      StockCategory.toilet => const IconData(0xf8d8, fontFamily: 'AuthIcons'),
      StockCategory.tools => const IconData(0xf6a9, fontFamily: 'AuthIcons'),
      StockCategory.electronics => const IconData(
        0xf593,
        fontFamily: 'AuthIcons',
      ),
      StockCategory.furniture => const IconData(
        0xf447,
        fontFamily: 'AuthIcons',
      ),
      _ => const IconData(0xf7cf, fontFamily: 'AuthIcons'),
    };
    return ExcludeSemantics(
      child: Icon(data, size: size, color: color),
    );
  }
}

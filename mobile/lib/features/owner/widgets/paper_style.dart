import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';

abstract final class PaperIcons() {
  static const note = IconData(0xf44c, fontFamily: 'AuthIcons');
  static const emptyFolder = IconData(0xf434, fontFamily: 'AuthIcons');
}

abstract final class PaperText() {
  static TextStyle get rowTitle => TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
  );
  static TextStyle get lineTitle => TextStyle(
    fontSize: 13,
    height: 20 / 13,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
  );
  static TextStyle get lineSub =>
      TextStyle(fontSize: 11, height: 20 / 11, color: HomeColors.muted);
  static TextStyle get amount => TextStyle(
    fontSize: 13,
    height: 20 / 13,
    fontWeight: FontWeight.w700,
    color: HomeColors.text,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

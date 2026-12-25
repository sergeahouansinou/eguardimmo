import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';

abstract final class MapIcons() {
  static const zone = IconData(0xf4e3, fontFamily: 'AuthIcons');
  static const myPosition = IconData(0xf6ee, fontFamily: 'AuthIcons');
  static const agency = IconData(0xf5cc, fontFamily: 'AuthIcons');
  static const next = IconData(0xf50a, fontFamily: 'AuthIcons');
  static const back = IconData(0xf3cf, fontFamily: 'AuthIcons');
  static const clear = IconData(0xf36e, fontFamily: 'AuthIcons');
}

abstract final class MapLayout() {
  static const sideInset = 12.0;
  static const searchTop = 10.0;
  static const searchHeight = 40.0;
  static const zoneTop = 68.0;
  static const control = 40.0;
  static const controlRight = 14.0;
  static const filterBottom = 84.0;
  static const positionBottom = 26.0;
  static const countBottom = 20.0;
  static const panelInset = 10.0;
  static const panelHeight = 264.0;
  static const selectedAnchor = 230.0;
  static const pinHeight = 28.0;
  static const pinTip = 6.0;
  static const pinHitPadding = 8.0;
}

abstract final class MapColors() {
  static Color get water =>
      EgBrightness.pick(const Color(0xFFE9F0F2), EgTokens.darkBgMuted);
  static Color get handle =>
      EgBrightness.pick(const Color(0xFFDDE4E5), EgTokens.darkBorderDefault);
  static Color get separator =>
      EgBrightness.pick(const Color(0xFF9AAAAE), EgTokens.darkTextSubtle);
  static const shadow = Color(0x2E14202A);
}

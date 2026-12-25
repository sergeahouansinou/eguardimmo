import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';

abstract final class HomeColors() {
  static Color get background =>
      EgBrightness.pick(const Color(0xFFF6F8F8), EgTokens.darkBgPage);
  static Color get surface =>
      EgBrightness.pick(const Color(0xFFEEF2F2), EgTokens.darkBgMuted);
  static Color get card =>
      EgBrightness.pick(const Color(0xFFFFFFFF), EgTokens.darkBgSurface);
  static const onAccent = Color(0xFFFFFFFF);
  static const accentFill = Color(0xFF1A6F84);
  static const accentDarkFill = Color(0xFF145A6B);
  static const errorFill = Color(0xFFB42318);
  static Color get inkFill =>
      EgBrightness.pick(const Color(0xFF14202A), const Color(0xFF334349));
  static Color get line =>
      EgBrightness.pick(const Color(0xFFE8EEEF), EgTokens.darkBorderDefault);
  static Color get control =>
      EgBrightness.pick(const Color(0xFFD3DCDE), EgTokens.darkBorderDefault);
  static Color get text =>
      EgBrightness.pick(const Color(0xFF14202A), EgTokens.darkTextDefault);
  static Color get text2 =>
      EgBrightness.pick(const Color(0xFF334349), EgTokens.darkTextMuted);
  static Color get muted =>
      EgBrightness.pick(const Color(0xFF5F7176), EgTokens.darkTextSubtle);
  static Color get accent =>
      EgBrightness.pick(const Color(0xFF1A6F84), EgTokens.darkActionOnSubtle);
  static Color get accentDark =>
      EgBrightness.pick(const Color(0xFF145A6B), EgTokens.darkActionOnSubtle);
  static Color get accentTint =>
      EgBrightness.pick(const Color(0xFFE3F1F5), EgTokens.darkActionSubtle);
  static Color get chipSelected =>
      EgBrightness.pick(const Color(0xFFEDF5F7), EgTokens.darkActionSubtle);
  static Color get thumbTop =>
      EgBrightness.pick(const Color(0xFFEDF5F7), EgTokens.darkActionSubtle);
  static Color get thumbBottom =>
      EgBrightness.pick(const Color(0xFFDCE9ED), EgTokens.darkBorderDefault);
  static const pin = Color(0xFF7FB8C7);
  static Color get error =>
      EgBrightness.pick(const Color(0xFFB42318), EgTokens.darkTextDanger);
  static const coverBase = Color(0xFF14202A);
}

abstract final class HomeIcons() {
  static const search = IconData(0xf4a5, fontFamily: 'AuthIcons');
  static const pin = IconData(0xf456, fontFamily: 'AuthIcons');
  static const locate = IconData(0xf455, fontFamily: 'AuthIcons');
  static const chevronDown = IconData(0xf5d5, fontFamily: 'AuthIcons');
  static const account = IconData(0xf47d, fontFamily: 'AuthIcons');
  static const list = IconData(0xf6e8, fontFamily: 'AuthIcons');
  static const cards = IconData(0xf7aa, fontFamily: 'AuthIcons');
  static const videoPlay = IconData(0xf488, fontFamily: 'AuthIcons');
  static const videoOff = IconData(0xf771, fontFamily: 'AuthIcons');
  static const bell = IconData(0xf3e1, fontFamily: 'AuthIcons');
  static const space = IconData(0xf5a2, fontFamily: 'AuthIcons');
  static const heart = IconData(0xf442, fontFamily: 'AuthIcons');
  static const heartFilled = IconData(0xf443, fontFamily: 'AuthIcons');
  static const chevron = IconData(0xf3d3, fontFamily: 'AuthIcons');
  static const rooms = IconData(0xf588, fontFamily: 'AuthIcons');
  static const capacity = IconData(0xf741, fontFamily: 'AuthIcons');
  static const area = IconData(0xf804, fontFamily: 'AuthIcons');
  static const details = IconData(0xf3fb, fontFamily: 'AuthIcons');
  static const share = IconData(0xf4ca, fontFamily: 'AuthIcons');
  static const detailsSheet = IconData(0xf424, fontFamily: 'AuthIcons');
  static const more = IconData(0xf46a, fontFamily: 'AuthIcons');
  static const filter = IconData(0xf7dc, fontFamily: 'AuthIcons');
  static const close = IconData(0xf404, fontFamily: 'AuthIcons');
  static const visit = IconData(0xf5b2, fontFamily: 'AuthIcons');
  static const reviews = IconData(0xf822, fontFamily: 'AuthIcons');
  static const review = IconData(0xf37e, fontFamily: 'AuthIcons');
  static const report = IconData(0xf66f, fontFamily: 'AuthIcons');
  static const plus = IconData(0xf489, fontFamily: 'AuthIcons');
  static const minus = IconData(0xf70f, fontFamily: 'AuthIcons');
  static const apply = IconData(0xf3fd, fontFamily: 'AuthIcons');
  static const toastCheck = IconData(0xf3fe, fontFamily: 'AuthIcons');
}

abstract final class HomeLayout() {
  static const screenInset = 10.0;
  static const headerGutter = 26.0;
  static const contentGutter = 20.0;
  static const sectionGutter = 22.0;
  static const tapTarget = 44.0;
}

/// Teintes neutres des publications du fil, dans l'esprit d'un réseau social.
abstract final class PostColors() {
  static Color get text =>
      EgBrightness.pick(const Color(0xFF050505), EgTokens.darkTextDefault);
  static Color get muted =>
      EgBrightness.pick(const Color(0xFF65676B), EgTokens.darkTextSubtle);
  static Color get divider =>
      EgBrightness.pick(const Color(0xFFCED0D4), EgTokens.darkBorderDefault);
  static Color get band =>
      EgBrightness.pick(const Color(0xFFF0F2F5), EgTokens.darkBgMuted);
  static const gap = 8.0;
}

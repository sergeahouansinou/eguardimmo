import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';

abstract final class DetailColors() {
  static Color get okTint =>
      EgBrightness.pick(const Color(0xFFECFDF3), EgTokens.darkSuccessBg);
  static Color get okText =>
      EgBrightness.pick(const Color(0xFF067647), EgTokens.darkSuccessBorder);
  static Color get neutralTint =>
      EgBrightness.pick(const Color(0xFFE9EEF0), EgTokens.darkBgMuted);
  static Color get neutralText =>
      EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted);
  static Color get border =>
      EgBrightness.pick(const Color(0xFFDDE4E5), EgTokens.darkBorderDefault);
  static Color get topLine =>
      EgBrightness.pick(const Color(0x2414202A), const Color(0x24FFFFFF));
  static Color get dockLine =>
      EgBrightness.pick(const Color(0x1F14202A), const Color(0x1FFFFFFF));
}

abstract final class DetailIcons() {
  static const back = IconData(0xf3cf, fontFamily: 'AuthIcons');
  static const cancellation = IconData(0xf5b0, fontFamily: 'AuthIcons');
  static const note = IconData(0xf44c, fontFamily: 'AuthIcons');
  static const lock = IconData(0xf4c8, fontFamily: 'AuthIcons');
  static const map = IconData(0xf703, fontFamily: 'AuthIcons');
  static const check = IconData(0xf3fd, fontFamily: 'AuthIcons');

  static const _amenities = {
    'heating': IconData(0xf864, fontFamily: 'AuthIcons'),
    'elevator': IconData(0xf52a, fontFamily: 'AuthIcons'),
    'parking': IconData(0xf36f, fontFamily: 'AuthIcons'),
    'wifi': IconData(0xf89b, fontFamily: 'AuthIcons'),
    'kitchen': IconData(0xf672, fontFamily: 'AuthIcons'),
    'washer': IconData(0xf8d8, fontFamily: 'AuthIcons'),
  };

  static IconData amenity(String id) => _amenities[id] ?? check;
}

abstract final class ReviewIcons() {
  static const star = IconData(0xf822, fontFamily: 'AuthIcons');
  static const starEmpty = IconData(0xf81f, fontFamily: 'AuthIcons');
  static const verified = IconData(0xf5cc, fontFamily: 'AuthIcons');
  static const write = IconData(0xf37e, fontFamily: 'AuthIcons');
  static const close = IconData(0xf404, fontFamily: 'AuthIcons');
  static const zoom = IconData(0xf4a5, fontFamily: 'AuthIcons');
  static const done = IconData(0xf3fe, fontFamily: 'AuthIcons');
  static const details = IconData(0xf3fb, fontFamily: 'AuthIcons');
  static const share = IconData(0xf4ca, fontFamily: 'AuthIcons');
}

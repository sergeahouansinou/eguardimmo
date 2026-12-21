import 'package:flutter/material.dart';

abstract final class DetailColors() {
  static const okTint = Color(0xFFECFDF3);
  static const okText = Color(0xFF067647);
  static const neutralTint = Color(0xFFE9EEF0);
  static const neutralText = Color(0xFF0B2E38);
  static const border = Color(0xFFDDE4E5);
  static const topLine = Color(0x2414202A);
  static const dockLine = Color(0x1F14202A);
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

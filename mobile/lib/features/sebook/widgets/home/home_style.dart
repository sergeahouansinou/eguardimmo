import 'package:flutter/material.dart';

abstract final class HomeColors() {
  static const background = Color(0xFFF6F8F8);
  static const surface = Color(0xFFEEF2F2);
  static const white = Color(0xFFFFFFFF);
  static const line = Color(0xFFE8EEEF);
  static const control = Color(0xFFD3DCDE);
  static const text = Color(0xFF14202A);
  static const text2 = Color(0xFF334349);
  static const muted = Color(0xFF5F7176);
  static const accent = Color(0xFF1A6F84);
  static const accentDark = Color(0xFF145A6B);
  static const accentTint = Color(0xFFE3F1F5);
  static const chipSelected = Color(0xFFEDF5F7);
  static const thumbTop = Color(0xFFEDF5F7);
  static const thumbBottom = Color(0xFFDCE9ED);
  static const pin = Color(0xFF7FB8C7);
  static const error = Color(0xFFB42318);
  static const coverBase = Color(0xFF14202A);
}

abstract final class HomeIcons() {
  static const search = IconData(0xf4a5, fontFamily: 'AuthIcons');
  static const pin = IconData(0xf456, fontFamily: 'AuthIcons');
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
  static const toastCheck = IconData(0xf3fe, fontFamily: 'AuthIcons');
}

abstract final class HomeLayout() {
  static const screenInset = 10.0;
  static const headerGutter = 26.0;
  static const contentGutter = 20.0;
  static const sectionGutter = 22.0;
  static const tapTarget = 44.0;
}

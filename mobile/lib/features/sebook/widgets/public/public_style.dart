import 'package:flutter/material.dart';

abstract final class PublicColors() {
  static const border = Color(0xFFD3DCDE);
  static const line = Color(0xFFDFE6E7);
  static const headerLine = Color(0xFFD9E1E3);
  static const ok = Color(0xFF067647);
  static const dark = Color(0xFF0B2E38);
  static const chevron = Color(0xFF9AAAAE);
  static const dot = Color(0xFF9AAAAE);
  static const circle = Color(0xFFF1F9FB);
  static const pressed = Color(0xFFF1F6F7);
  static const track = Color(0xFFE9EEF0);
  static const avatar = Color(0x1F1A6F84);
  static const dangerTint = Color(0xFFFEF3F2);
  static const badgeOnPhoto = Color(0xF2FFFFFF);
  static const selectChevron = Color(0xFF5B7076);
}

abstract final class PublicIcons() {
  static const search = IconData(0xf4a5, fontFamily: 'AuthIcons');
  static const pin = IconData(0xf456, fontFamily: 'AuthIcons');
  static const phone = IconData(0xf4b9, fontFamily: 'AuthIcons');
  static const mail = IconData(0xf423, fontFamily: 'AuthIcons');
  static const chevron = IconData(0xf3d3, fontFamily: 'AuthIcons');
  static const chevronDown = IconData(0xf5d5, fontFamily: 'AuthIcons');
  static const check = IconData(0xf3fd, fontFamily: 'AuthIcons');
  static const emptyAgencies = IconData(0xf8b5, fontFamily: 'AuthIcons');
  static const emptyListings = IconData(0xf6ca, fontFamily: 'AuthIcons');
  static const emptyFavorites = IconData(0xf447, fontFamily: 'AuthIcons');
  static const emptyCategory = IconData(0xf442, fontFamily: 'AuthIcons');
  static const heartFilled = IconData(0xf443, fontFamily: 'AuthIcons');
  static const verified = IconData(0xf5cc, fontFamily: 'AuthIcons');
  static const star = IconData(0xf822, fontFamily: 'AuthIcons');
  static const report = IconData(0xf66f, fontFamily: 'AuthIcons');
  static const chat = IconData(0xf8bc, fontFamily: 'AuthIcons');
  static const toastCheck = IconData(0xf3fe, fontFamily: 'AuthIcons');
}

abstract final class PublicLayout() {
  static const gutter = 16.0;
  static const tapTarget = 44.0;
  static const controlHeight = 40.0;
  static const radius = 14.0;
}

abstract final class PublicText() {
  static const body = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: Color(0xFF14202A),
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    color: Color(0xFF5F7176),
  );
  static const tiny = TextStyle(
    fontSize: 11,
    height: 14 / 11,
    color: Color(0xFF5F7176),
  );
  static const heading = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: Color(0xFF14202A),
  );
  static const price = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: Color(0xFF14202A),
  );
}

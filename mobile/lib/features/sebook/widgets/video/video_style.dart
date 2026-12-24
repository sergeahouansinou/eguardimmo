import 'package:flutter/material.dart';

abstract final class VideoColors() {
  static const backdrop = Color(0xFF000000);
  static const stage = Color(0xFF14202A);
  static const sheet = Color(0xFF161C24);
  static const field = Color(0xFF242D39);
  static const commentAvatar = Color(0xFF2B3440);
  static const commentAvatarRing = Color(0xFFBFD8DF);
  static const agencyAvatar = Color(0xFF1A2330);
  static const tags = Color(0xFFA9D3DE);
  static const white = Color(0xFFFFFFFF);
  static const destructive = Color(0xFFB42318);
  static const accent = Color(0xFF1A6F84);
  static const white92 = Color.fromRGBO(255, 255, 255, .92);
  static const white75 = Color.fromRGBO(255, 255, 255, .75);
  static const white70 = Color.fromRGBO(255, 255, 255, .7);
  static const white62 = Color.fromRGBO(255, 255, 255, .62);
  static const white60 = Color.fromRGBO(255, 255, 255, .6);
  static const white50 = Color.fromRGBO(255, 255, 255, .5);
  static const white20 = Color.fromRGBO(255, 255, 255, .2);
  static const progressTrack = Color.fromRGBO(255, 255, 255, .18);
  static const bone = Color.fromRGBO(255, 255, 255, .12);
  static const errorText = Color(0xFFFDA29B);
  static const shade = Color.fromRGBO(0, 0, 0, .5);
  static const scrim = Color(0x6614202A);
}

abstract final class VideoIcons() {
  static const play = IconData(0xf488, fontFamily: 'AuthIcons');
  static const like = IconData(0xf442, fontFamily: 'AuthIcons');
  static const liked = IconData(0xf443, fontFamily: 'AuthIcons');
  static const comments = IconData(0xf8bc, fontFamily: 'AuthIcons');
  static const save = IconData(0xf3e9, fontFamily: 'AuthIcons');
  static const saved = IconData(0xf3ea, fontFamily: 'AuthIcons');
  static const share = IconData(0xf51e, fontFamily: 'AuthIcons');
  static const more = IconData(0xf46a, fontFamily: 'AuthIcons');
  static const pin = IconData(0xf456, fontFamily: 'AuthIcons');
  static const listing = IconData(0xf3fb, fontFamily: 'AuthIcons');
  static const close = IconData(0xf404, fontFamily: 'AuthIcons');
  static const report = IconData(0xf42c, fontFamily: 'AuthIcons');
  static const delete = IconData(0xf4c4, fontFamily: 'AuthIcons');
  static const send = IconData(0xf734, fontFamily: 'AuthIcons');
  static const empty = IconData(0xf771, fontFamily: 'AuthIcons');
}

/// Côtes de la maquette 28 (page 390 px) : colonne d'actions et bloc
/// d'information se posent 18 px au-dessus de la barre d'onglets.
abstract final class VideoLayout() {
  static const aboveTabBar = 18.0;
  static const actionsInset = 6.0;
  static const actionsWidth = 52.0;
  static const infoLeft = 16.0;
  static const infoRight = 78.0;
  static const posterTop = 110.0;
  static const progressHeight = 3.0;
  static const headerReserve = 108.0;
}

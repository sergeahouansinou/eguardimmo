import 'package:flutter/widgets.dart';

import 'planche_icon_codes.dart';

/// Icônes Cupertino de la police `AuthIcons`, telles que les planches les
/// désignent (`&#xf3d3;` = [chevronRight]). Constantes uniquement : l'élagage
/// des icônes du build release reste actif.
abstract final class PlancheIcons() {
  /// Icône de la police par son codepoint (`0xf3d3`). Tout codepoint présent
  /// dans la police est accepté ; un autre lève une erreur au lieu de s'afficher
  /// en carré vide.
  static IconData of(int code) {
    final icon = plancheIconByCode[code];
    if (icon == null) {
      throw ArgumentError.value(code, 'code', 'absent de AuthIcons');
    }
    return icon;
  }

  static const arrowCounterclockwise = IconData(
    0xf21c,
    fontFamily: 'AuthIcons',
  );
  static const arrowDown = IconData(0xf35d, fontFamily: 'AuthIcons');
  static const arrowUp = IconData(0xf366, fontFamily: 'AuthIcons');
  static const xmarkCircleFill = IconData(0xf36e, fontFamily: 'AuthIcons');
  static const pencil = IconData(0xf37e, fontFamily: 'AuthIcons');
  static const chevronBack = IconData(0xf3cf, fontFamily: 'AuthIcons');
  static const chevronRight = IconData(0xf3d3, fontFamily: 'AuthIcons');
  static const bell = IconData(0xf3e1, fontFamily: 'AuthIcons');
  static const bellFill = IconData(0xf3e2, fontFamily: 'AuthIcons');
  static const camera = IconData(0xf3f5, fontFamily: 'AuthIcons');
  static const checkmark = IconData(0xf3fd, fontFamily: 'AuthIcons');
  static const checkmarkCircle = IconData(0xf3fe, fontFamily: 'AuthIcons');
  static const checkmarkCircleFill = IconData(0xf3ff, fontFamily: 'AuthIcons');
  static const circle = IconData(0xf401, fontFamily: 'AuthIcons');
  static const xmark = IconData(0xf404, fontFamily: 'AuthIcons');
  static const xmarkCircle = IconData(0xf405, fontFamily: 'AuthIcons');
  static const personCropCircle = IconData(0xf419, fontFamily: 'AuthIcons');
  static const envelope = IconData(0xf422, fontFamily: 'AuthIcons');
  static const envelopeFill = IconData(0xf423, fontFamily: 'AuthIcons');
  static const eye = IconData(0xf424, fontFamily: 'AuthIcons');
  static const flag = IconData(0xf42c, fontFamily: 'AuthIcons');
  static const gear = IconData(0xf43c, fontFamily: 'AuthIcons');
  static const heart = IconData(0xf442, fontFamily: 'AuthIcons');
  static const house = IconData(0xf447, fontFamily: 'AuthIcons');
  static const infoCircle = IconData(0xf44c, fontFamily: 'AuthIcons');
  static const locationFill = IconData(0xf456, fontFamily: 'AuthIcons');
  static const ellipsis = IconData(0xf46a, fontFamily: 'AuthIcons');
  static const person3Fill = IconData(0xf47c, fontFamily: 'AuthIcons');
  static const person = IconData(0xf47d, fontFamily: 'AuthIcons');
  static const personBadgePlus = IconData(0xf47f, fontFamily: 'AuthIcons');
  static const plus = IconData(0xf489, fontFamily: 'AuthIcons');
  static const arrowClockwise = IconData(0xf49a, fontFamily: 'AuthIcons');
  static const search = IconData(0xf4a5, fontFamily: 'AuthIcons');
  static const sunMax = IconData(0xf4b6, fontFamily: 'AuthIcons');
  static const phone = IconData(0xf4b8, fontFamily: 'AuthIcons');
  static const phoneFill = IconData(0xf4b9, fontFamily: 'AuthIcons');
  static const clock = IconData(0xf4be, fontFamily: 'AuthIcons');
  static const trash = IconData(0xf4c4, fontFamily: 'AuthIcons');
  static const lock = IconData(0xf4c8, fontFamily: 'AuthIcons');
  static const lockFill = IconData(0xf4c9, fontFamily: 'AuthIcons');
  static const share = IconData(0xf4ca, fontFamily: 'AuthIcons');
  static const arrow2Circlepath = IconData(0xf4e3, fontFamily: 'AuthIcons');
  static const arrowDownDoc = IconData(0xf4ed, fontFamily: 'AuthIcons');
  static const arrowRight = IconData(0xf50a, fontFamily: 'AuthIcons');
  static const arrowSwap = IconData(0xf516, fontFamily: 'AuthIcons');
  static const bellSlash = IconData(0xf58c, fontFamily: 'AuthIcons');
  static const briefcaseFill = IconData(0xf5a2, fontFamily: 'AuthIcons');
  static const bubbleLeftFill = IconData(0xf5a6, fontFamily: 'AuthIcons');
  static const calendar = IconData(0xf5b0, fontFamily: 'AuthIcons');
  static const checkmarkSealFill = IconData(0xf5cc, fontFamily: 'AuthIcons');
  static const checkmarkShield = IconData(0xf5cd, fontFamily: 'AuthIcons');
  static const checkmarkShieldFill = IconData(0xf5ce, fontFamily: 'AuthIcons');
  static const chevronDown = IconData(0xf5d5, fontFamily: 'AuthIcons');
  static const creditcard = IconData(0xf616, fontFamily: 'AuthIcons');
  static const docOnDoc = IconData(0xf634, fontFamily: 'AuthIcons');
  static const docText = IconData(0xf638, fontFamily: 'AuthIcons');
  static const docTextFill = IconData(0xf639, fontFamily: 'AuthIcons');
  static const exclamationmark = IconData(0xf655, fontFamily: 'AuthIcons');
  static const exclamationmarkCircle = IconData(
    0xf658,
    fontFamily: 'AuthIcons',
  );
  static const exclamationmarkCircleFill = IconData(
    0xf659,
    fontFamily: 'AuthIcons',
  );
  static const exclamationmarkTriangle = IconData(
    0xf660,
    fontFamily: 'AuthIcons',
  );
  static const exclamationmarkTriangleFill = IconData(
    0xf661,
    fontFamily: 'AuthIcons',
  );
  static const eyeSlash = IconData(0xf662, fontFamily: 'AuthIcons');
  static const globe = IconData(0xf68d, fontFamily: 'AuthIcons');
  static const hammer = IconData(0xf6a9, fontFamily: 'AuthIcons');
  static const handRaised = IconData(0xf6b1, fontFamily: 'AuthIcons');
  static const link = IconData(0xf6e5, fontFamily: 'AuthIcons');
  static const lockShield = IconData(0xf6fe, fontFamily: 'AuthIcons');
  static const lockShieldFill = IconData(0xf6ff, fontFamily: 'AuthIcons');
  static const moon = IconData(0xf716, fontFamily: 'AuthIcons');
  static const moonStars = IconData(0xf71a, fontFamily: 'AuthIcons');
  static const paintbrush = IconData(0xf72e, fontFamily: 'AuthIcons');
  static const paperclip = IconData(0xf732, fontFamily: 'AuthIcons');
  static const pencilEllipsisRectangle = IconData(
    0xf73c,
    fontFamily: 'AuthIcons',
  );
  static const personCropCircleBadgeXmark = IconData(
    0xf74c,
    fontFamily: 'AuthIcons',
  );
  static const photo = IconData(0xf767, fontFamily: 'AuthIcons');
  static const qrcode = IconData(0xf78c, fontFamily: 'AuthIcons');
  static const shield = IconData(0xf7cf, fontFamily: 'AuthIcons');
  static const shieldFill = IconData(0xf7d0, fontFamily: 'AuthIcons');
  static const shieldLefthalfFill = IconData(0xf7d1, fontFamily: 'AuthIcons');
  static const signature = IconData(0xf7d8, fontFamily: 'AuthIcons');
  static const speaker2Fill = IconData(0xf7ec, fontFamily: 'AuthIcons');
  static const starFill = IconData(0xf822, fontFamily: 'AuthIcons');
  static const tray = IconData(0xf871, fontFamily: 'AuthIcons');
  static const wrenchFill = IconData(0xf8a1, fontFamily: 'AuthIcons');
  static const zoomIn = IconData(0xf8ac, fontFamily: 'AuthIcons');
  static const zoomOut = IconData(0xf8ad, fontFamily: 'AuthIcons');
  static const building2Fill = IconData(0xf8b5, fontFamily: 'AuthIcons');
  static const chartBarAltFill = IconData(0xf8b7, fontFamily: 'AuthIcons');
  static const chatBubble2 = IconData(0xf8bc, fontFamily: 'AuthIcons');
  static const chatBubble2Fill = IconData(0xf8bd, fontFamily: 'AuthIcons');
  static const chatBubbleFill = IconData(0xf8be, fontFamily: 'AuthIcons');
  static const deviceLaptop = IconData(0xf8cd, fontFamily: 'AuthIcons');
  static const devicePhonePortrait = IconData(0xf8cf, fontFamily: 'AuthIcons');
  static const docCheckmark = IconData(0xf8d2, fontFamily: 'AuthIcons');
  static const docPerson = IconData(0xf8d4, fontFamily: 'AuthIcons');
  static const ellipsisVertical = IconData(0xf8da, fontFamily: 'AuthIcons');
  static const moneyEuroCircle = IconData(0xf8ed, fontFamily: 'AuthIcons');
  static const moneyEuroCircleFill = IconData(0xf8ee, fontFamily: 'AuthIcons');
  static const squareArrowRight = IconData(0xf90e, fontFamily: 'AuthIcons');
  static const squareList = IconData(0xf914, fontFamily: 'AuthIcons');
}

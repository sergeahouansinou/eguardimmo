import 'package:flutter/widgets.dart';

abstract final class EndIcons() {
  static const document = IconData(0xf639, fontFamily: 'AuthIcons');
  static const warning = IconData(0xf661, fontFamily: 'AuthIcons');
  static const mail = IconData(0xf422, fontFamily: 'AuthIcons');
  static const refresh = IconData(0xf49a, fontFamily: 'AuthIcons');
  static const done = IconData(0xf3ff, fontFamily: 'AuthIcons');
  static const refused = IconData(0xf36e, fontFamily: 'AuthIcons');
  static const note = IconData(0xf44c, fontFamily: 'AuthIcons');
  static const truce = IconData(0xf7e7, fontFamily: 'AuthIcons');
  static const calendar = IconData(0xf5b0, fontFamily: 'AuthIcons');
  static const tick = IconData(0xf3fd, fontFamily: 'AuthIcons');
}

abstract final class EndFormat() {
  static String slash(DateTime? date) => date == null
      ? ''
      : '${date.day.toString().padLeft(2, '0')}/'
            '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

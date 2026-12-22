import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

enum AppearanceMode(
  final String code,
  final String summary,
  final String label,
  final IconData icon,
  final ThemeMode themeMode,
) {
  light('light', 'Mode clair', 'Clair', PlancheIcons.sunMax, ThemeMode.light),
  dark('dark', 'Mode sombre', 'Sombre', PlancheIcons.moon, ThemeMode.dark),
  system(
    'system',
    'Selon l’appareil',
    'Système',
    PlancheIcons.devicePhonePortrait,
    ThemeMode.system,
  );

  static AppearanceMode fromCode(String? code) => values.firstWhere(
    (mode) => mode.code == code,
    orElse: () => AppearanceMode.system,
  );
}

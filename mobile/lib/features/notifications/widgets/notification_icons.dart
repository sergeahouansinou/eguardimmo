import 'package:flutter/widgets.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/app_notification.dart';

/// Glyphe et pastille d'une notification : le glyphe suit le type (famille
/// avant le point), la teinte suit `tone`.
abstract final class NotificationIcons() {
  static IconData of(String type, NotificationTone tone) {
    final family = type.split('.').first;
    final code = switch (family) {
      'messaging' => 0xf8bd,
      'lease' || 'leases' => 0xf7d8,
      'compliance' || 'inspections' => 0xf661,
      'planning' => 0xf3fe,
      'mandates' => 0xf516,
      _ when type.contains('support') => 0xf419,
      _ when type.contains('privacy') || type.contains('export') => 0xf4ed,
      'rent' || 'recovery' || 'ownerfunds' => 0xf8ee,
      _ => null,
    };
    if (code != null) return PlancheIcons.of(code);
    return switch (tone) {
      NotificationTone.success => PlancheIcons.checkmarkCircleFill,
      NotificationTone.warning => PlancheIcons.exclamationmarkTriangle,
      NotificationTone.danger => PlancheIcons.exclamationmarkCircle,
      NotificationTone.info => PlancheIcons.bell,
    };
  }

  static Color background(NotificationTone tone) => switch (tone) {
    NotificationTone.danger => PlancheColors.errorTint,
    NotificationTone.warning => PlancheColors.warningTint,
    NotificationTone.success ||
    NotificationTone.info => PlancheColors.accentTint,
  };

  static Color foreground(NotificationTone tone) => switch (tone) {
    NotificationTone.danger => PlancheColors.error,
    NotificationTone.warning => PlancheColors.warning,
    NotificationTone.success ||
    NotificationTone.info => PlancheColors.accentDark,
  };
}

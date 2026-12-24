import 'dart:async';

import 'package:flutter/services.dart';

/// Copie d'un secret (clé TOTP, codes de secours) : le presse-papiers est
/// lisible par les autres applications, donc il est vidé au bout de
/// [lifetime] s'il contient encore ce texte.
abstract final class SensitiveClipboard() {
  static const lifetime = Duration(seconds: 60);

  static Future<void> copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    Timer(lifetime, () => unawaited(_clearIfUnchanged(text)));
  }

  static Future<void> _clearIfUnchanged(String text) async {
    final current = await Clipboard.getData(Clipboard.kTextPlain);
    if (current?.text == text) {
      await Clipboard.setData(const ClipboardData(text: ''));
    }
  }
}

import 'dart:math';

import 'package:eguardimmo/core/theme/app_palette.dart';
import 'package:eguardimmo/features/agency/recovery/widgets/recovery_style.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

double _ratio(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + .05) / (min(x, y) + .05);
}

void main() {
  const p = AppPalette.dark;

  test('en sombre, le rouge est lisible en texte comme en fond de bouton', () {
    expect(_ratio(p.danger, p.surface), greaterThanOrEqualTo(4.5));
    expect(_ratio(p.onDanger, p.danger), greaterThanOrEqualTo(4.5));
  });

  test('en sombre, la pastille d’alerte du recouvrement est lisible', () {
    expect(
      _ratio(BadgeTone.warn.color(p), p.surface),
      greaterThanOrEqualTo(4.5),
    );
  });
}

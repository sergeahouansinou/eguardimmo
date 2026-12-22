import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('of renvoie la constante nommée du même codepoint', () {
    expect(PlancheIcons.of(0xf3d3), PlancheIcons.chevronRight);
    expect(PlancheIcons.of(0xf3cf), PlancheIcons.chevronBack);
    expect(PlancheIcons.of(0xf3d3).fontFamily, 'AuthIcons');
  });

  test('un codepoint absent de la police lève une erreur', () {
    expect(() => PlancheIcons.of(0x1234), throwsArgumentError);
  });

  test('les jetons CSS de la planche 207 sont exacts', () {
    expect(PlancheColors.background.toARGB32(), 0xFFF6F8F8);
    expect(PlancheColors.surface.toARGB32(), 0xFFEEF2F2);
    expect(PlancheColors.text.toARGB32(), 0xFF14202A);
    expect(PlancheColors.accent.toARGB32(), 0xFF1A6F84);
    expect(PlancheColors.accentDark.toARGB32(), 0xFF145A6B);
    expect(PlancheColors.accentTint.toARGB32(), 0xFFE3F1F5);
    expect(PlancheColors.error.toARGB32(), 0xFFB42318);
    expect(PlancheColors.okDark.toARGB32(), 0xFF067647);
    expect(PlancheColors.warning.toARGB32(), 0xFF0B2E38);
    expect(PlancheColors.warningTint.toARGB32(), 0xFFE9EEF0);
    expect(PlancheColors.box.toARGB32(), 0xFFD3DCDE);
  });
}

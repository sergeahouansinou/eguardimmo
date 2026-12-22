import 'package:eguardimmo/core/theme/app_palette.dart';
import 'package:eguardimmo/core/theme/app_typography.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('thème partagé et planche 207 (tableau « Couleurs »)', () {
    const palette = AppPalette.light;
    final expected = <String, (Color, int)>{
      'Fond': (palette.background, 0xFFF6F8F8),
      'Surface': (palette.surfaceMuted, 0xFFEEF2F2),
      'Bordure': (palette.border, 0xFFDDE4E5),
      'Texte': (palette.text, 0xFF14202A),
      'Teal': (palette.primary, 0xFF1A6F84),
      'Teal survol': (palette.onPrimarySoft, 0xFF145A6B),
      'Marine': (palette.onAccent, 0xFF0B2E38),
      'Succès': (palette.onSuccessSoft, 0xFF067647),
      'Succès fond': (palette.successSoft, 0xFFECFDF3),
      'Alerte': (palette.onWarningSoft, 0xFF0B2E38),
      'Alerte fond': (palette.warningSoft, 0xFFE9EEF0),
      'Erreur': (palette.danger, 0xFFB42318),
      'Erreur fond': (palette.dangerSoft, 0xFFFEF3F2),
      'Secondaire': (palette.textMuted, 0xFF334349),
      'Citron (marque)': (palette.accent, 0xFFC6EC4F),
    };
    expected.forEach((name, pair) {
      test(name, () => expect(pair.$1.toARGB32(), pair.$2));
    });

    test('les jetons du kit suivent le thème là où ils se recoupent', () {
      expect(PlancheColors.background, palette.background);
      expect(PlancheColors.text, palette.text);
      expect(PlancheColors.accent, palette.primary);
      expect(PlancheColors.error, palette.danger);
      expect(PlancheColors.warning, palette.onWarningSoft);
      expect(PlancheColors.warningTint, palette.warningSoft);
    });
  });

  group('typographie (tableau « Typographie »)', () {
    final theme = AppTypography.textTheme(
      const Color(0xFF14202A),
      const Color(0xFF5F7176),
    );

    test('titre de page : Inter 20 · 600', () {
      expect(theme.headlineSmall!.fontSize, 20);
      expect(theme.headlineSmall!.fontWeight, FontWeight.w600);
    });

    test('t1 14 · 600, t2 12 · 400, t3 11 · 400', () {
      expect(theme.labelLarge!.fontSize, 14);
      expect(theme.labelLarge!.fontWeight, FontWeight.w600);
      expect(theme.bodySmall!.fontSize, 12);
      expect(theme.bodySmall!.fontWeight, FontWeight.w400);
      expect(theme.labelSmall!.fontSize, 11);
      expect(theme.labelSmall!.fontWeight, FontWeight.w400);
    });

    test(
      'styles du kit : t1 14/20 w600, t2 12/16, t3 11/14, chiffres tabulaires',
      () {
        expect(PlancheText.t1.fontSize, 14);
        expect(PlancheText.t1.height, 20 / 14);
        expect(PlancheText.t1.fontWeight, FontWeight.w600);
        expect(
          PlancheText.t1.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        expect(PlancheText.t2.fontSize, 12);
        expect(PlancheText.t3.fontSize, 11);
        expect(
          PlancheText.amt.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
      },
    );
  });
}

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/core/theme/brightness_sync.dart';
import 'package:eguardimmo/core/theme/tokens.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:eguardimmo/features/sebook/widgets/home/home_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/harness.dart';

class const _Probe() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: HomeColors.background,
    child: Text('Sonde', style: PlancheText.t1),
  );
}

class _StubbornPainter(final List<Color> painted) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => painted.add(HomeColors.background);

  @override
  bool shouldRepaint(_StubbornPainter oldDelegate) => false;
}

double _contrast(Color foreground, Color background) {
  final over = Color.alphaBlend(foreground, background);
  final a = over.computeLuminance();
  final b = background.computeLuminance();
  return ((a > b ? a : b) + 0.05) / ((a > b ? b : a) + 0.05);
}

Widget _app(ThemeMode mode, Widget home) => MaterialApp(
  theme: AppTheme.light(),
  darkTheme: AppTheme.dark(),
  themeMode: mode,
  builder: (context, child) => EgBrightnessSync(child: child!),
  home: home,
);

Color _probeBackground(WidgetTester tester) => tester
    .widget<ColoredBox>(
      find.descendant(
        of: find.byType(_Probe),
        matching: find.byType(ColoredBox),
      ),
    )
    .color;

Color _textColor(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text).first);
  return paragraph.text.style!.color!;
}

void main() {
  testWidgets('la bascule à chaud reconstruit un widget const', (tester) async {
    await tester.pumpWidget(_app(ThemeMode.light, const _Probe()));
    expect(_probeBackground(tester), const Color(0xFFF6F8F8));
    expect(_textColor(tester, 'Sonde'), const Color(0xFF14202A));

    await tester.pumpWidget(_app(ThemeMode.dark, const _Probe()));
    await tester.pumpAndSettle();
    expect(_probeBackground(tester), EgTokens.darkBgPage);
    expect(_textColor(tester, 'Sonde'), EgTokens.darkTextDefault);

    await tester.pumpWidget(_app(ThemeMode.light, const _Probe()));
    await tester.pumpAndSettle();
    expect(_probeBackground(tester), const Color(0xFFF6F8F8));
  });

  testWidgets('la bascule repeint un peintre qui refuse de repeindre', (
    tester,
  ) async {
    final painted = <Color>[];
    final home = CustomPaint(
      size: const Size(10, 10),
      painter: _StubbornPainter(painted),
    );
    await tester.pumpWidget(_app(ThemeMode.light, home));
    await tester.pumpWidget(_app(ThemeMode.dark, home));
    await tester.pumpAndSettle();

    expect(painted.last, EgTokens.darkBgPage);
  });

  test('en clair les jetons sont inchangés', () {
    expect(HomeColors.background, const Color(0xFFF6F8F8));
    expect(HomeColors.card, const Color(0xFFFFFFFF));
    expect(HomeColors.accent, const Color(0xFF1A6F84));
    expect(PlancheColors.error, const Color(0xFFB42318));
    expect(PlancheText.t2.color, const Color(0xFF5F7176));
  });

  testWidgets('en sombre les textes et boutons pleins restent lisibles', (
    tester,
  ) async {
    await tester.pumpWidget(_app(ThemeMode.dark, const _Probe()));

    for (final surface in [
      HomeColors.background,
      HomeColors.card,
      HomeColors.surface,
    ]) {
      for (final ink in [
        HomeColors.text,
        HomeColors.text2,
        HomeColors.muted,
        HomeColors.accent,
        HomeColors.accentDark,
        HomeColors.error,
        PlancheColors.okDark,
        PlancheColors.warning,
      ]) {
        expect(_contrast(ink, surface), greaterThanOrEqualTo(4.5));
      }
    }
    for (final fill in [
      HomeColors.accentFill,
      HomeColors.accentDarkFill,
      HomeColors.errorFill,
      HomeColors.inkFill,
      PlancheColors.nightFill,
    ]) {
      expect(_contrast(HomeColors.onAccent, fill), greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('le compte déconnecté est sombre et lisible', (tester) async {
    await pumpApp(
      tester,
      handler: (_) => null,
      signedIn: false,
      location: RouteName.account,
      themeMode: ThemeMode.dark,
    );

    final background = tester
        .widgetList<Scaffold>(find.byType(Scaffold))
        .map((scaffold) => scaffold.backgroundColor)
        .nonNulls
        .last;
    expect(background, EgTokens.darkBgPage);
    final texts = tester.widgetList<RichText>(find.byType(RichText));
    expect(texts, isNotEmpty);
    expect(find.text('Se connecter'), findsOneWidget);
    for (final title in texts) {
      final color = title.text.style?.color;
      if (color == null || color == HomeColors.onAccent) continue;
      expect(
        _contrast(color, background),
        greaterThanOrEqualTo(4.5),
        reason: title.text.toPlainText(),
      );
    }
    expect(
      SystemChrome.latestStyle?.statusBarIconBrightness,
      isNot(Brightness.dark),
    );
  });
}

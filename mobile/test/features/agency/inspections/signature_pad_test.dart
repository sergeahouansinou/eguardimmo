import 'dart:io';
import 'dart:typed_data';

import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/inspections/widgets/signature_pad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Future<void> _scribble(WidgetTester tester, Finder pad) async {
  final center = tester.getCenter(pad);
  final gesture = await tester.startGesture(center);
  await gesture.moveBy(const Offset(40, 10));
  await gesture.moveBy(const Offset(-20, 30));
  await gesture.up();
  await tester.pump();
}

Widget _app(Widget child) => Provider<AppClock>.value(
  value: AppClock(read: () => DateTime(2026, 11, 16, 14, 30)),
  child: MaterialApp(theme: AppTheme.light(), home: child),
);

void main() {
  group('pavé de signature', () {
    testWidgets('enregistre les tracés et s’efface', (tester) async {
      final controller = SignaturePadController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(Scaffold(body: SignaturePad(controller: controller))),
      );
      expect(controller.hasDrawn, isFalse);
      await _scribble(tester, find.byType(SignaturePad));
      expect(controller.hasDrawn, isTrue);
      expect(controller.strokes.single.length, greaterThan(2));
      expect(controller.isDrawing, isFalse);
      controller.clear();
      expect(controller.hasDrawn, isFalse);
    });

    testWidgets('pendant le tracé, le contrôleur signale le doigt posé', (
      tester,
    ) async {
      final controller = SignaturePadController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(Scaffold(body: SignaturePad(controller: controller))),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(SignaturePad)),
      );
      expect(controller.isDrawing, isTrue);
      await gesture.up();
      expect(controller.isDrawing, isFalse);
    });

    testWidgets('exporte un PNG sans rien tracer : null', (tester) async {
      final controller = SignaturePadController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(Scaffold(body: SignaturePad(controller: controller))),
      );
      expect(await controller.export(), isNull);
    });

    testWidgets('exporte un PNG blanc et encre avec ses pixels', (
      tester,
    ) async {
      final controller = SignaturePadController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(Scaffold(body: SignaturePad(controller: controller))),
      );
      await _scribble(tester, find.byType(SignaturePad));
      final image = (await tester.runAsync(controller.export))!;
      expect(image.png.take(8).toList(), [137, 80, 78, 71, 13, 10, 26, 10]);
      expect(image.pdf.width, greaterThan(0));
      final rgb = Uint8List.fromList(ZLibCodec().decode(image.pdf.data));
      expect(rgb.length, image.pdf.width * image.pdf.height * 3);
      expect(rgb.take(3).toList(), [255, 255, 255]);
      final inked = rgb.any((value) => value < 100);
      expect(inked, isTrue);
    });
  });
}

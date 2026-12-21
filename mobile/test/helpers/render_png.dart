import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

bool _fontsLoaded = false;

/// Charge Inter et AuthIcons pour que les captures reproduisent la maquette.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  Future<void> register(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file'));
    }
    await loader.load();
  }

  await register('Inter', [
    'Inter-Regular.ttf',
    'Inter-Medium.ttf',
    'Inter-SemiBold.ttf',
    'Inter-Bold.ttf',
  ]);
  await register('AuthIcons', ['AuthIcons.ttf']);
  _fontsLoaded = true;
}

/// Enregistre l'écran affiché en PNG (402 × 874 pt, rapport 2) sous [path],
/// pour le comparer à la planche rendue par `shoot.sh`. Le widget testé doit
/// être enveloppé dans un `RepaintBoundary` portant [boundaryKey].
Future<void> savePng(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String path,
) async {
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(path).writeAsBytes(bytes!.buffer.asUint8List());
  });
}

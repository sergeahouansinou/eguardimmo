import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const shotsDirectory =
    '/private/tmp/claude-501/s/221759063909/scratchpad/shots';

/// Enregistre en PNG (rapport 2) le cadre de la page [screen] affichée.
Future<void> captureScreen(
  WidgetTester tester,
  Type screen,
  String name,
) async {
  final directory = Directory(shotsDirectory);
  if (!directory.existsSync()) return;
  final boundary = tester
      .renderObjectList<RenderRepaintBoundary>(
        find.ancestor(
          of: find.byType(screen),
          matching: find.byType(RepaintBoundary),
        ),
      )
      .first;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$shotsDirectory/flutter_$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
  });
}

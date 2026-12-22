import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _shots = '/private/tmp/claude-501/s/221759063909/scratchpad/shots';

/// Enregistre la vue entière (feuilles et dialogues compris) en PNG, rapport 2.
Future<void> captureView(WidgetTester tester, String name) async {
  if (!Directory(_shots).existsSync()) return;
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & view.size, pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$_shots/flutter_$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
  });
}

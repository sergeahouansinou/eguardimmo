import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'properties_api.dart';
import 'properties_harness.dart';

/// Ouvre la route à 375 px puis à 320 px en texte ×2 et vérifie qu'aucun
/// RenderFlex ne déborde. Le bandeau d'affichage de la liste des biens, qui
/// reste sous l'écran testé, est écarté : il n'appartient pas à l'écran.
Future<void> expectNoOverflow(
  WidgetTester tester, {
  required String route,
  required Object arguments,
  PropertiesApi Function()? server,
}) async {
  for (final width in [375.0, 320.0]) {
    final previous = FlutterError.onError;
    final overflows = <String>[];
    FlutterError.onError = (details) {
      final text = details.toString();
      if (text.contains('overflowed')) {
        overflows.add(text);
      } else {
        previous?.call(details);
      }
    };
    try {
      await openProperties(
        tester,
        route: route,
        arguments: arguments,
        server: server?.call(),
        size: Size(width, 1400),
        textScale: 2,
      );
    } finally {
      FlutterError.onError = previous;
    }
    expect(
      overflows.where((text) => !text.contains('display_bar.dart')),
      isEmpty,
      reason: 'largeur $width',
    );
  }
}

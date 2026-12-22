import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpPlanche(
  WidgetTester tester,
  Widget child, {
  double width = 375,
  double height = 800,
  double textScale = 1,
  bool scroll = true,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: app!,
      ),
      home: Scaffold(
        body: scroll
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: child,
              )
            : child,
      ),
    ),
  );
}

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  double width = 375,
  double height = 800,
  double textScale = 1,
}) => pumpPlanche(
  tester,
  screen,
  width: width,
  height: height,
  textScale: textScale,
  scroll: false,
);

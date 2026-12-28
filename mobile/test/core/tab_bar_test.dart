import 'dart:typed_data';

import 'package:eguardimmo/core/theme/app_palette.dart';
import 'package:eguardimmo/core/widgets/tab_bar/glass_tab_bar.dart';
import 'package:eguardimmo/core/widgets/tab_bar/shell_tab_bar.dart';
import 'package:eguardimmo/core/widgets/tab_bar/tab_icon_raster.dart';
import 'package:eguardimmo/core/widgets/tab_bar/tab_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _items = [
  TabItem(icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Accueil'),
  TabItem(icon: Icons.search, activeIcon: Icons.search, label: 'Explorer'),
  TabItem(
    icon: Icons.person_outline,
    activeIcon: Icons.person,
    label: 'Compte',
  ),
];

Future<List<int>> _pump(
  WidgetTester tester, {
  int index = 0,
  TargetPlatform platform = TargetPlatform.iOS,
}) async {
  final chosen = <int>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(
        platform: platform,
        extensions: const [AppPalette.light],
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: ShellTabBar(
            items: _items,
            index: index,
            system: false,
            onChanged: chosen.add,
          ),
        ),
      ),
    ),
  );
  return chosen;
}

void main() {
  testWidgets('toucher un onglet le choisit une fois', (tester) async {
    final chosen = await _pump(tester);
    await tester.tap(find.text('Compte'));
    await tester.pumpAndSettle();
    expect(chosen, [2]);
  });

  testWidgets('toucher l’onglet courant ne rappelle rien', (tester) async {
    final chosen = await _pump(tester, index: 1);
    await tester.tap(find.text('Explorer'));
    await tester.pumpAndSettle();
    expect(chosen, isEmpty);
  });

  testWidgets('glisser le doigt choisit l’onglet le plus proche', (
    tester,
  ) async {
    final chosen = await _pump(tester);
    final bar = find.byType(GlassTabBar);
    final width = tester.getSize(bar).width;
    await tester.drag(bar, Offset(width * .7, 0));
    await tester.pumpAndSettle();
    expect(chosen, [2]);
  });

  testWidgets('onglet courant annoncé, étiquettes lisibles', (tester) async {
    await _pump(tester, index: 1);
    final node = tester.getSemantics(find.bySemanticsLabel('Explorer'));
    expect(node.flagsCollection.isButton, isTrue);
    expect(find.bySemanticsLabel('Accueil'), findsOneWidget);
  });

  testWidgets('la barre ne déborde pas à 320 px, texte agrandi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android : barre plate, le toucher choisit l’onglet', (
    tester,
  ) async {
    final chosen = await _pump(tester, platform: TargetPlatform.android);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(GlassTabBar), findsNothing);
    await tester.tap(find.text('Compte'));
    await tester.pumpAndSettle();
    expect(chosen, [2]);
  });

  test('glyphe converti en PNG valide', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final bytes = await TabIconRaster.png(Icons.home, size: 25, scale: 3);
    expect(
      bytes.sublist(0, 8),
      Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
    );
  });
}

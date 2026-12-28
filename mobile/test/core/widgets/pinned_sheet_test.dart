import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/forms/select_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _open(WidgetTester tester, {double scale = 1}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showSelectSheet<int>(
              context,
              title: 'Pays',
              options: [
                for (var i = 1; i <= 40; i++)
                  SelectOption(value: i, label: 'Pays $i'),
              ],
            ),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Ouvrir'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('le titre et la recherche restent en place au défilement', (
    tester,
  ) async {
    await _open(tester);
    final title = tester.getTopLeft(find.text('Pays'));
    final search = tester.getTopLeft(find.byType(TextField));
    await tester.drag(find.text('Pays 5'), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Pays')), title);
    expect(tester.getTopLeft(find.byType(TextField)), search);
    expect(find.text('Pays 1').hitTestable(), findsNothing);
  });

  testWidgets('petit écran, texte doublé et clavier : aucun débordement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _open(tester, scale: 2);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/core/widgets/sub_page_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pied : un message s’affiche au-dessus, jamais par-dessus', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: SubPageScaffold(
          title: 'Écran',
          fallbackRoute: '/',
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('Fait.'))),
              child: const Text('Agir'),
            ),
          ),
          footer: FilledButton(onPressed: () {}, child: const Text('Pied')),
        ),
      ),
    );
    await tester.tap(find.text('Agir'));
    await tester.pumpAndSettle();

    final snackBar = tester.getRect(find.byType(SnackBar));
    final footer = tester.getRect(find.text('Pied'));
    expect(snackBar.bottom, lessThanOrEqualTo(footer.top));
  });
}

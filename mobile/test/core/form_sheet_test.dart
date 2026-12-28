import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:eguardimmo/core/widgets/form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(
    WidgetTester tester, {
    required bool pinnedHeader,
    required VoidCallback onSubmit,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppSheet<void>(
                context,
                pinnedHeader: pinnedHeader,
                builder: (_) => FormSheet(
                  title: 'Saisie',
                  error: 'Champ requis',
                  onSubmit: onSubmit,
                  children: [
                    for (var i = 1; i <= 30; i++)
                      SizedBox(height: 48, child: Text('Champ $i')),
                  ],
                ),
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

  for (final pinnedHeader in [false, true]) {
    testWidgets(
      'titre, erreur et action restent en place, seuls les champs défilent '
      '(pinnedHeader: $pinnedHeader)',
      (tester) async {
        var submitted = 0;
        await open(
          tester,
          pinnedHeader: pinnedHeader,
          onSubmit: () => submitted++,
        );

        final title = tester.getTopLeft(find.text('Saisie'));
        final action = tester.getTopLeft(find.text('Continuer'));
        final field = tester.getTopLeft(find.text('Champ 1'));
        expect(find.text('Continuer').hitTestable(), findsOneWidget);
        expect(find.text('Champ requis').hitTestable(), findsOneWidget);

        await tester.drag(find.text('Champ 3'), const Offset(0, -300));
        await tester.pumpAndSettle();

        expect(tester.getTopLeft(find.text('Saisie')), title);
        expect(tester.getTopLeft(find.text('Continuer')), action);
        expect(tester.getTopLeft(find.text('Champ 1')).dy, lessThan(field.dy));

        await tester.tap(find.text('Continuer'));
        expect(submitted, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('sur une hauteur trop faible, toute la feuille défile', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 280)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester, pinnedHeader: false, onSubmit: () {});

    expect(tester.takeException(), isNull);
    final title = tester.getTopLeft(find.text('Saisie'));
    await tester.drag(find.text('Saisie'), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Saisie')).dy, lessThan(title.dy));
  });
}

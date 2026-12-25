import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planche_harness.dart';

void main() {
  testWidgets('PlancheField : un seul œil commandé de l’extérieur', (
    tester,
  ) async {
    var revealed = false;
    await pumpPlanche(
      tester,
      StatefulBuilder(
        builder: (context, setState) => Column(
          children: [
            PlancheField(
              label: 'Un',
              placeholder: 'a',
              obscure: true,
              revealed: revealed,
              onToggleReveal: () => setState(() => revealed = !revealed),
            ),
            PlancheField(
              label: 'Deux',
              placeholder: 'b',
              obscure: true,
              revealed: revealed,
              showReveal: false,
            ),
          ],
        ),
      ),
    );
    expect(find.byTooltip('Afficher le mot de passe'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).last).obscureText,
      isTrue,
    );
    await tester.tap(find.byTooltip('Afficher le mot de passe'));
    await tester.pump();
    for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(field.obscureText, isFalse);
    }
    expect(find.byTooltip('Masquer le mot de passe'), findsOneWidget);
  });

  testWidgets('PlancheField : autocorrect coupé et style de code centré', (
    tester,
  ) async {
    await pumpPlanche(
      tester,
      const PlancheField(
        label: 'Code',
        placeholder: '000000',
        autocorrect: false,
        textAlign: TextAlign.center,
        inputStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
    expect(field.textAlign, TextAlign.center);
    expect(field.style?.fontSize, 22);
  });

  testWidgets('PlancheButton destructive : fond rouge, texte blanc', (
    tester,
  ) async {
    await pumpPlanche(
      tester,
      PlancheButton(
        label: 'Supprimer définitivement',
        tone: PlancheButtonTone.destructive,
        onPressed: () {},
      ),
    );
    final decorated = tester.widgetList<DecoratedBox>(
      find.ancestor(
        of: find.text('Supprimer définitivement'),
        matching: find.byType(DecoratedBox),
      ),
    );
    final fills = [
      for (final box in decorated)
        if (box.decoration is BoxDecoration)
          (box.decoration as BoxDecoration).color,
    ];
    expect(fills, contains(PlancheColors.error));
    final text = tester.widget<Text>(find.text('Supprimer définitivement'));
    expect(text.style?.color, PlancheColors.onAccent);
  });

  testWidgets('PlancheSteps annonce l’étape courante', (tester) async {
    await pumpPlanche(tester, const PlancheSteps(total: 3, current: 1));
    expect(find.bySemanticsLabel('Étape 2 sur 3'), findsOneWidget);
  });

  testWidgets('PlancheCircleIcon dessine le disque et le glyphe', (
    tester,
  ) async {
    await pumpPlanche(
      tester,
      const PlancheCircleIcon(
        icon: PlancheIcons.lockShield,
        size: 56,
        glyph: 26,
      ),
    );
    expect(tester.getSize(find.byType(PlancheCircleIcon)), const Size(56, 56));
    expect(tester.widget<Icon>(find.byType(Icon)).size, 26);
  });

  testWidgets('PlancheTextButton : icône avant le libellé sur demande', (
    tester,
  ) async {
    await pumpPlanche(
      tester,
      PlancheTextButton(
        label: 'Copier',
        icon: PlancheIcons.docOnDoc,
        iconFirst: true,
        onPressed: () {},
      ),
    );
    expect(
      tester.getTopLeft(find.byType(Icon)).dx,
      lessThan(tester.getTopLeft(find.text('Copier')).dx),
    );
  });
}

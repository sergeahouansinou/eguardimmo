import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planche_harness.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('extras sans débordement à 320 px, texte ×$scale', (
      tester,
    ) async {
      await pumpPlanche(
        tester,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            const PlancheFilterZone(
              children: [Text('Zone de filtres'), Text('Deux')],
            ),
            PlancheRegister(
              children: [
                PlancheRadioRow(
                  title: '[TEST] Plomberie Mobile avec un nom assez long',
                  subtitle: 'Plomberie · Électricité · Peinture',
                  selected: true,
                  onTap: () {},
                  divider: false,
                ),
                PlancheRadioRow(title: 'Autre', selected: false, onTap: () {}),
              ],
            ),
            PlancheCheckRow(
              label: 'Vérifier le joint du siphon et la fuite sous le meuble',
              checked: true,
              onChanged: (_) {},
            ),
            PlancheDropZone(
              label: 'Joindre le contrat (PDF, image, DOC)',
              onTap: () {},
            ),
            PlancheMoreRow(
              label: 'Ajouter des détails · 2 champs facultatifs',
              onTap: () {},
            ),
            const PlancheBanner(
              text: 'Cette intervention est clôturée depuis le 22 nov. 2026.',
            ),
            const PlancheTimelineItem(
              title: 'Intervention planifiée avec le fournisseur',
              date: '20 nov. 2026 à 09:30',
            ),
          ],
        ),
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('radio : choix exclusif exposé en sémantique', (tester) async {
    var picked = '';
    await pumpPlanche(
      tester,
      StatefulBuilder(
        builder: (context, setState) => Column(
          children: [
            for (final name in ['A', 'B'])
              PlancheRadioRow(
                title: name,
                selected: picked == name,
                onTap: () => setState(() => picked = name),
              ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('B'));
    await tester.pump();
    expect(picked, 'B');
    expect(
      tester.getSemantics(find.text('B')),
      matchesSemantics(
        label: 'B',
        isChecked: true,
        hasCheckedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
  });

  testWidgets('case à cocher : barre le libellé coché et bascule', (
    tester,
  ) async {
    var checked = false;
    await pumpPlanche(
      tester,
      StatefulBuilder(
        builder: (context, setState) => PlancheCheckRow(
          label: 'Joint remplacé',
          checked: checked,
          onChanged: (v) => setState(() => checked = v),
        ),
      ),
    );
    await tester.tap(find.text('Joint remplacé'));
    await tester.pump();
    expect(checked, isTrue);
    final style = tester.widget<Text>(find.text('Joint remplacé')).style;
    expect(style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('zone de dépôt et lien de détails : appui', (tester) async {
    var taps = 0;
    await pumpPlanche(
      tester,
      Column(
        children: [
          PlancheDropZone(label: 'Joindre un document', onTap: () => taps++),
          PlancheMoreRow(label: 'Ajouter des détails', onTap: () => taps += 10),
        ],
      ),
    );
    await tester.tap(find.text('Joindre un document'));
    await tester.tap(find.text('Ajouter des détails'));
    expect(taps, 11);
  });
}

import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planche_harness.dart';

void main() {
  group('boutons', () {
    testWidgets('bouton plein : appui, 44 px tactiles, teal et blanc', (
      tester,
    ) async {
      var taps = 0;
      await pumpPlanche(
        tester,
        PlancheButton(
          label: 'Enregistrer',
          icon: PlancheIcons.checkmarkCircle,
          onPressed: () => taps++,
        ),
      );
      await tester.tap(find.text('Enregistrer'));
      expect(taps, 1);
      expect(
        tester.getSize(find.byType(PlancheButton)).height,
        greaterThanOrEqualTo(44),
      );
      final pill = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(PlancheButton),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = pill.decoration! as BoxDecoration;
      expect(decoration.color, PlancheColors.accent);
      expect(decoration.borderRadius, BorderRadius.circular(20));
      expect(pill.constraints!.minHeight, 40);
    });

    testWidgets('bouton désactivé : opacité .45 et aucun appui', (
      tester,
    ) async {
      await pumpPlanche(
        tester,
        const PlancheButton(label: 'Désactivé', onPressed: null),
      );
      final opacity = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(PlancheButton),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacity.opacity, .45);
      expect(
        tester.getSemantics(find.byType(PlancheButton)),
        isNot(matchesSemantics(isEnabled: true)),
      );
    });

    testWidgets('chargement : spinner et appuis ignorés', (tester) async {
      var taps = 0;
      await pumpPlanche(
        tester,
        PlancheButton(label: 'Envoyer', loading: true, onPressed: () => taps++),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(PlancheButton));
      expect(taps, 0);
      expect(find.bySemanticsLabel('Envoyer, en cours'), findsOneWidget);
    });

    testWidgets('danger : blanc, texte et filet rouges', (tester) async {
      await pumpPlanche(
        tester,
        PlancheButton(
          label: 'Supprimer',
          tone: PlancheButtonTone.danger,
          onPressed: () {},
        ),
      );
      expect(
        tester.widget<Text>(find.text('Supprimer')).style!.color,
        PlancheColors.error,
      );
    });

    testWidgets('bouton secondaire et bouton texte : soulignés, appui', (
      tester,
    ) async {
      var taps = 0;
      await pumpPlanche(
        tester,
        Column(
          children: [
            PlancheGhostButton(label: 'Annuler', onPressed: () => taps++),
            PlancheTextButton(label: 'Voir le détail', onPressed: () => taps++),
            PlancheTextButton(
              label: 'Supprimer',
              tone: PlancheTextTone.danger,
              small: true,
              onPressed: () => taps++,
            ),
          ],
        ),
      );
      for (final label in ['Annuler', 'Voir le détail', 'Supprimer']) {
        await tester.tap(find.text(label));
      }
      expect(taps, 3);
      expect(
        tester.widget<Text>(find.text('Voir le détail')).style!.decoration,
        TextDecoration.underline,
      );
      expect(
        tester.widget<Text>(find.text('Supprimer')).style!.color,
        PlancheColors.error,
      );
      expect(tester.widget<Text>(find.text('Supprimer')).style!.fontSize, 13);
    });

    testWidgets('soulignement désactivable', (tester) async {
      await pumpPlanche(
        tester,
        PlancheTextButton(label: 'Non', underline: false, onPressed: () {}),
      );
      expect(
        tester.widget<Text>(find.text('Non')).style!.decoration,
        TextDecoration.none,
      );
    });

    testWidgets('bouton icône : infobulle, libellé, 44 px tactiles', (
      tester,
    ) async {
      var taps = 0;
      await pumpPlanche(
        tester,
        PlancheIconButton(
          icon: PlancheIcons.plus,
          label: 'Ajouter',
          tone: PlancheIconTone.accent,
          onPressed: () => taps++,
        ),
      );
      await tester.tap(find.byType(PlancheIconButton));
      expect(taps, 1);
      expect(find.byTooltip('Ajouter'), findsOneWidget);
      expect(find.bySemanticsLabel('Ajouter'), findsOneWidget);
      final size = tester.getSize(find.byType(PlancheTappable));
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
    });
  });

  group('interrupteur, segments, puces', () {
    testWidgets('interrupteur 48×28 : bascule et annonce son état', (
      tester,
    ) async {
      var value = false;
      await pumpPlanche(
        tester,
        StatefulBuilder(
          builder: (context, setState) => PlancheSwitch(
            value: value,
            label: 'Notifications par e-mail',
            onChanged: (v) => setState(() => value = v),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(PlancheSwitchTrack)),
        const Size(48, 28),
      );
      expect(tester.getSize(find.byType(PlancheTappable)).height, 44);
      await tester.tap(find.byType(PlancheSwitch));
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(find.bySemanticsLabel('Notifications par e-mail'), findsOneWidget);
      final track = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect((track.decoration! as BoxDecoration).color, PlancheColors.accent);
    });

    testWidgets('interrupteur désactivé : aucun changement', (tester) async {
      await pumpPlanche(
        tester,
        const PlancheSwitch(value: false, label: 'Réglage', onChanged: null),
      );
      await tester.tap(find.byType(PlancheSwitch));
      expect(tester.takeException(), isNull);
    });

    testWidgets('segments : toucher un segment, ou sa zone de 44 px', (
      tester,
    ) async {
      var selected = 'mois';
      await pumpPlanche(
        tester,
        StatefulBuilder(
          builder: (context, setState) => PlancheSegments<String>(
            label: 'Période',
            options: const [
              ('mois', 'Mois'),
              ('trimestre', 'Trim.'),
              ('annee', 'Année'),
            ],
            selected: selected,
            onSelected: (v) => setState(() => selected = v),
          ),
        ),
      );
      expect(tester.getSize(find.byType(PlancheSegments<String>)).height, 44);
      await tester.tap(find.text('Année'));
      expect(selected, 'annee');
      final box = tester.getRect(find.byType(PlancheSegments<String>));
      await tester.tapAt(Offset(box.left + 4, box.top + 2));
      expect(selected, 'mois');
    });

    testWidgets('puce : choisie, teinte danger et compteur', (tester) async {
      var taps = 0;
      await pumpPlanche(
        tester,
        PlancheChipRow(
          chips: [
            PlancheChip(label: 'Tous', selected: true, onTap: () => taps++),
            PlancheChip(
              label: 'Impayés',
              selected: false,
              tone: PlancheTone.danger,
              count: '3',
              onTap: () => taps++,
            ),
          ],
        ),
      );
      expect(
        tester.widget<Text>(find.text('Tous')).style!.color,
        PlancheColors.accentDark,
      );
      expect(
        tester.widget<Text>(find.text('Impayés')).style!.color,
        PlancheColors.error,
      );
      expect(find.bySemanticsLabel('Impayés, 3'), findsOneWidget);
      await tester.tap(find.text('Impayés'));
      expect(taps, 1);
      expect(
        tester.getSize(find.byType(PlancheChip).first).height,
        greaterThanOrEqualTo(44),
      );
    });

    testWidgets('case à cocher : coche et état annoncé', (tester) async {
      var value = false;
      await pumpPlanche(
        tester,
        StatefulBuilder(
          builder: (context, setState) => PlancheCheck(
            value: value,
            label: 'J’accepte',
            onChanged: (v) => setState(() => value = v),
          ),
        ),
      );
      await tester.tap(find.byType(PlancheCheck));
      await tester.pump();
      expect(value, isTrue);
      expect(find.byIcon(PlancheIcons.checkmark), findsOneWidget);
    });
  });
}

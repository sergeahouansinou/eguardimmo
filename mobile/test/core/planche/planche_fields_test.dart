import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planche_harness.dart';

void main() {
  group('PlancheField', () {
    testWidgets('saisie : libellé requis, placeholder, onChanged', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? changed;
      await pumpPlanche(
        tester,
        PlancheField(
          label: 'Nom complet',
          placeholder: 'Prénom et nom',
          isRequired: true,
          controller: controller,
          onChanged: (v) => changed = v,
        ),
      );
      expect(find.text('Prénom et nom'), findsOneWidget);
      expect(find.bySemanticsLabel('Nom complet, obligatoire'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Koffi Adjovi');
      expect(changed, 'Koffi Adjovi');
      expect(controller.text, 'Koffi Adjovi');
      expect(tester.getSize(find.byType(TextField)).height, lessThan(44));
    });

    testWidgets('astérisque rouge seulement si requis', (tester) async {
      await pumpPlanche(
        tester,
        const Column(
          children: [
            PlancheField(label: 'Nom', placeholder: 'x', isRequired: true),
            PlancheField(label: 'Téléphone', placeholder: 'y'),
          ],
        ),
      );
      final stars = find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().endsWith('\u00a0*') &&
            w.text.toPlainText().startsWith('Nom'),
      );
      expect(stars, findsOneWidget);
    });

    testWidgets('erreur : bordure rouge, message annoncé, 44 px', (
      tester,
    ) async {
      await pumpPlanche(
        tester,
        const PlancheField(
          label: 'Téléphone',
          placeholder: '+33 6 12 34 56 78',
          error: 'Numéro incomplet.',
        ),
      );
      expect(find.text('Numéro incomplet.'), findsOneWidget);
      final box = tester.widget<Container>(
        find
            .byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).border != null,
            )
            .first,
      );
      expect(
        ((box.decoration! as BoxDecoration).border! as Border).top.color,
        PlancheColors.error,
      );
      expect(box.constraints!.minHeight, 44);
    });

    testWidgets('focus : bordure teal', (tester) async {
      await pumpPlanche(
        tester,
        const PlancheField(label: 'E-mail', placeholder: 'vous@exemple.fr'),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      final box = tester.widget<Container>(
        find
            .byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).border != null,
            )
            .first,
      );
      expect(
        ((box.decoration! as BoxDecoration).border! as Border).top.color,
        PlancheColors.accent,
      );
    });

    testWidgets('mot de passe : masqué, l’œil le révèle', (tester) async {
      await pumpPlanche(
        tester,
        const PlancheField(
          label: 'Mot de passe',
          placeholder: 'Votre mot de passe',
          obscure: true,
        ),
      );
      TextField field() => tester.widget<TextField>(find.byType(TextField));
      expect(field().obscureText, isTrue);
      await tester.tap(find.byTooltip('Afficher le mot de passe'));
      await tester.pump();
      expect(field().obscureText, isFalse);
      expect(find.byTooltip('Masquer le mot de passe'), findsOneWidget);
    });

    testWidgets('multiligne : 96 px, 64 px dans un groupe', (tester) async {
      await pumpPlanche(
        tester,
        const Column(
          children: [
            PlancheField(
              label: 'Message',
              placeholder: 'Écrivez…',
              multiline: true,
            ),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Note',
                  placeholder: 'Écrivez…',
                  multiline: true,
                ),
              ],
            ),
          ],
        ),
      );
      final boxes = tester.widgetList<Container>(
        find.byWidgetPredicate(
          (w) => w is Container && w.constraints?.minHeight != null,
        ),
      );
      expect(boxes.map((c) => c.constraints!.minHeight), containsAll([96, 64]));
    });

    testWidgets('groupe : libellé de 122 px à gauche, filet entre les champs', (
      tester,
    ) async {
      await pumpPlanche(
        tester,
        const PlancheFieldGroup(
          children: [
            PlancheField(label: 'Nom', placeholder: 'Prénom et nom'),
            PlancheField(label: 'E-mail', placeholder: 'vous@exemple.fr'),
          ],
        ),
      );
      final label = tester.getRect(find.text('Nom'));
      final input = tester.getRect(find.byType(TextField).first);
      expect(input.left - label.left, greaterThanOrEqualTo(122 + 8));
      final rules = find.descendant(
        of: find.byType(PlancheFieldGroup),
        matching: find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == PlancheColors.line,
        ),
      );
      expect(rules, findsOneWidget);
    });

    testWidgets('groupe, texte agrandi : le libellé passe au-dessus', (
      tester,
    ) async {
      await pumpPlanche(
        tester,
        const PlancheFieldGroup(
          children: [PlancheField(label: 'Nom', placeholder: 'Prénom')],
        ),
        textScale: 2,
        width: 320,
      );
      final label = tester.getRect(find.text('Nom'));
      final input = tester.getRect(find.byType(TextField));
      expect(input.top, greaterThanOrEqualTo(label.bottom));
      expect(tester.takeException(), isNull);
    });

    testWidgets('champ désactivé : aucune saisie', (tester) async {
      await pumpPlanche(
        tester,
        const PlancheField(
          label: 'Pays',
          placeholder: 'France',
          enabled: false,
        ),
      );
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });
  });

  group('recherche et choix', () {
    testWidgets('recherche : 40 px, effacement dès qu’il y a du texte', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final seen = <String>[];
      await pumpPlanche(
        tester,
        PlancheSearchField(
          controller: controller,
          placeholder: 'Rechercher un locataire…',
          onChanged: seen.add,
        ),
      );
      expect(tester.getSize(find.byType(PlancheSearchField)).height, 44.0 - 4);
      expect(find.byTooltip('Effacer la recherche'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Adjovi');
      await tester.pump();
      await tester.tap(find.byTooltip('Effacer la recherche'));
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(seen, ['Adjovi', '']);
    });

    testWidgets('choix : valeur affichée, feuille d’options, sélection', (
      tester,
    ) async {
      String? selected = 'fr';
      await pumpPlanche(
        tester,
        StatefulBuilder(
          builder: (context, setState) => PlancheSelectField<String>(
            label: 'Langue',
            placeholder: 'Choisir',
            selected: selected,
            options: const [
              PlancheOption(value: 'fr', label: 'Français'),
              PlancheOption(value: 'en', label: 'English'),
            ],
            onSelected: (v) => setState(() => selected = v),
          ),
        ),
      );
      expect(find.text('Français'), findsOneWidget);
      await tester.tap(find.text('Français'));
      await tester.pumpAndSettle();
      expect(find.text('English'), findsOneWidget);
      expect(find.byIcon(PlancheIcons.checkmark), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(selected, 'en');
      expect(find.text('English'), findsOneWidget);
    });

    testWidgets('choix vide : placeholder discret', (tester) async {
      await pumpPlanche(
        tester,
        PlancheSelectField<String>(
          label: 'Pays',
          placeholder: 'Choisir un pays',
          selected: null,
          options: const [PlancheOption(value: 'fr', label: 'France')],
          onSelected: (_) {},
          error: 'Choisissez un pays.',
        ),
      );
      expect(
        tester.widget<Text>(find.text('Choisir un pays')).style!.color,
        PlancheColors.muted,
      );
      expect(find.text('Choisissez un pays.'), findsOneWidget);
    });
  });
}

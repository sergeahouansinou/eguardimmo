import 'dart:ui' show Tristate;

import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planche_harness.dart';

void main() {
  group('PlancheList et PlancheRow', () {
    testWidgets('ligne : titre, sous-titre, icône, chevron et appui', (
      tester,
    ) async {
      var taps = 0;
      await pumpPlanche(
        tester,
        PlancheList(
          children: [
            PlancheRow(
              title: 'Sécurité',
              subtitle: 'Mot de passe',
              icon: PlancheIcons.shieldLefthalfFill,
              onTap: () => taps++,
            ),
            const PlancheRow(title: 'Sans action', overline: 'E-mail'),
          ],
        ),
      );
      expect(find.text('Sécurité'), findsOneWidget);
      expect(find.text('Mot de passe'), findsOneWidget);
      expect(find.text('E-mail'), findsOneWidget);
      expect(find.byIcon(PlancheIcons.chevronRight), findsOneWidget);
      expect(tester.getSize(find.byType(PlancheRow).first).height, 56);
      expect(tester.getSize(find.byType(PlancheRow).last).height, 54);
      await tester.tap(find.text('Sécurité'));
      expect(taps, 1);
    });

    testWidgets('liste : un filet entre chaque ligne, cadre --bx de rayon 14', (
      tester,
    ) async {
      await pumpPlanche(
        tester,
        const PlancheList(
          children: [
            PlancheRow(title: 'A'),
            PlancheRow(title: 'B'),
            PlancheRow(title: 'C'),
          ],
        ),
      );
      final rules = find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == PlancheColors.line,
      );
      expect(rules, findsNWidgets(2));
      final frame = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(PlancheList),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = frame.decoration as BoxDecoration;
      expect(decoration.color, PlancheColors.white);
      expect(decoration.borderRadius, BorderRadius.circular(14));
      expect((decoration.border! as Border).top.color, PlancheColors.box);
    });

    testWidgets('ligne courte : 52 px minimum', (tester) async {
      await pumpPlanche(tester, const PlancheRow(title: 'Mot'));
      expect(tester.getSize(find.byType(PlancheRow)).height, 52);
    });

    testWidgets('sans cadre : plus de bordure', (tester) async {
      await pumpPlanche(
        tester,
        const PlancheList(framed: false, children: [PlancheRow(title: 'A')]),
      );
      expect(
        find.descendant(
          of: find.byType(PlancheList),
          matching: find.byType(ClipRRect),
        ),
        findsNothing,
      );
    });

    testWidgets('variante danger : titre rouge, chevron pâle', (tester) async {
      await pumpPlanche(
        tester,
        PlancheRow(title: 'Déconnexion', danger: true, onTap: () {}),
      );
      final title = tester.widget<Text>(find.text('Déconnexion'));
      expect(title.style!.color, PlancheColors.error);
      final chevron = tester.widget<Icon>(
        find.byIcon(PlancheIcons.chevronRight),
      );
      expect(chevron.color, PlancheColors.errorBorder);
    });

    testWidgets('interrupteur : toucher la ligne bascule le réglage', (
      tester,
    ) async {
      var value = false;
      await pumpPlanche(
        tester,
        StatefulBuilder(
          builder: (context, setState) => PlancheRow(
            title: 'Notifications push',
            switchValue: value,
            onSwitchChanged: (v) => setState(() => value = v),
          ),
        ),
      );
      expect(find.byIcon(PlancheIcons.chevronRight), findsNothing);
      await tester.tap(find.text('Notifications push'));
      await tester.pump();
      expect(value, isTrue);
      final semantics = tester.getSemantics(find.byType(PlancheRow));
      expect(semantics.flagsCollection.isToggled, Tristate.isTrue);
    });

    testWidgets('statut et action à droite sans débordement', (tester) async {
      await pumpPlanche(
        tester,
        PlancheList(
          children: [
            PlancheRow(
              title: 'Double authentification',
              subtitle: 'Application d’authentification',
              icon: PlancheIcons.qrcode,
              badge: const PlancheBadge(
                label: 'Désactivée',
                tone: PlancheTone.warning,
              ),
              onTap: () {},
            ),
            PlancheRow(
              title: 'Google',
              subtitle: 'koffi.adjovi@exemple.fr',
              trailing: PlancheTextButton(
                label: 'Délier',
                small: true,
                tone: PlancheTextTone.danger,
                onPressed: () {},
              ),
            ),
          ],
        ),
        width: 320,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Désactivée'), findsOneWidget);
      expect(find.text('Délier'), findsOneWidget);
    });
  });

  group('éléments simples', () {
    testWidgets('badge : texte coloré par teinte, puce blanche en overlay', (
      tester,
    ) async {
      await pumpPlanche(
        tester,
        const Column(
          children: [
            PlancheBadge(label: 'Payé', tone: PlancheTone.ok),
            PlancheBadge(label: 'En retard', tone: PlancheTone.danger),
            PlancheBadge(label: 'Sur photo', overlay: true),
          ],
        ),
      );
      expect(
        tester.widget<Text>(find.text('Payé')).style!.color,
        PlancheColors.okDark,
      );
      expect(
        tester.widget<Text>(find.text('En retard')).style!.color,
        PlancheColors.error,
      );
      expect(
        tester.widget<Text>(find.text('Sur photo')).style!.color,
        PlancheColors.text,
      );
    });

    testWidgets('statuts multiples séparés par un point médian', (
      tester,
    ) async {
      await pumpPlanche(
        tester,
        const PlancheBadgeRow(
          badges: [
            PlancheBadge(label: 'A'),
            PlancheBadge(label: 'B'),
          ],
        ),
      );
      expect(find.text('·'), findsOneWidget);
    });

    testWidgets('note, clé-valeur, filet, pastille et avatar', (tester) async {
      await pumpPlanche(
        tester,
        const Column(
          children: [
            PlancheNote(
              text: 'Un lien a été envoyé.',
              icon: PlancheIcons.infoCircle,
            ),
            PlancheKeyValueList(
              rows: [
                PlancheKeyValue(label: 'Mode de paiement', value: 'Carte'),
                PlancheKeyValue(label: 'Initié le', value: '5 nov. 2026'),
              ],
            ),
            PlancheDivider(),
            PlancheIconTile(icon: PlancheIcons.envelope),
            PlancheAvatar(initials: 'KA', size: PlancheAvatarSize.large),
          ],
        ),
      );
      expect(find.text('Un lien a été envoyé.'), findsOneWidget);
      expect(find.text('Carte'), findsOneWidget);
      expect(find.byIcon(PlancheIcons.envelope), findsOneWidget);
      expect(tester.getSize(find.byType(PlancheAvatar)), const Size(56, 56));
      expect(tester.getSize(find.byType(PlancheIconTile)), const Size(24, 24));
    });

    test('initiales : deux lettres au plus, en majuscules', () {
      expect(PlancheAvatar.initialsOf('koffi adjovi'), 'KA');
      expect(PlancheAvatar.initialsOf('  Marie  Claire Dupont '), 'MC');
      expect(PlancheAvatar.initialsOf(''), '');
    });

    testWidgets('avatar 44 et 32 px', (tester) async {
      await pumpPlanche(
        tester,
        const Column(
          children: [
            PlancheAvatar(initials: 'JD'),
            PlancheAvatar(initials: 'JD', size: PlancheAvatarSize.small),
          ],
        ),
      );
      final sizes = tester
          .widgetList<PlancheAvatar>(find.byType(PlancheAvatar))
          .map((a) => tester.getSize(find.byWidget(a)).width);
      expect(sizes, [44, 32]);
    });

    testWidgets('carte : cadre blanc et appui', (tester) async {
      var taps = 0;
      await pumpPlanche(
        tester,
        PlancheCard(onTap: () => taps++, child: const Text('Contenu')),
      );
      await tester.tap(find.text('Contenu'));
      expect(taps, 1);
    });

    testWidgets(
      'indicateurs : deux colonnes, le dernier isolé prend la ligne',
      (tester) async {
        await pumpPlanche(
          tester,
          const PlancheKpiGroup(
            items: [
              PlancheKpi(
                label: 'Payé en 2026',
                value: '1 640,00 €',
                tone: PlancheTone.ok,
              ),
              PlancheKpi(label: 'En cours', value: '820,00 €'),
              PlancheKpi(label: 'Reste dû', value: '0,00 €'),
            ],
          ),
        );
        final width = tester.getSize(find.byType(PlancheKpiGroup)).width;
        expect(tester.getSize(find.byType(PlancheKpi).last).width, width - 2);
        expect(
          tester.getSize(find.byType(PlancheKpi).first).width,
          lessThan(width / 2),
        );
      },
    );

    testWidgets('en-tête de section : titre, action et filet', (tester) async {
      var taps = 0;
      await pumpPlanche(
        tester,
        PlancheSectionHeader(
          title: 'Mes espaces',
          rule: true,
          action: PlancheTextButton(
            label: 'Changer',
            small: true,
            icon: PlancheIcons.chevronRight,
            onPressed: () => taps++,
          ),
        ),
      );
      expect(find.text('Mes espaces'), findsOneWidget);
      await tester.tap(find.text('Changer'));
      expect(taps, 1);
    });

    testWidgets('états vide et erreur', (tester) async {
      var retries = 0;
      await pumpPlanche(
        tester,
        Column(
          children: [
            const PlancheEmpty(
              title: 'Aucun paiement',
              message: 'Aucun paiement ne correspond à ce filtre.',
            ),
            PlancheErrorState(
              message: 'Chargement impossible.',
              onRetry: () => retries++,
            ),
          ],
        ),
      );
      expect(find.text('Aucun paiement'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PlancheEmpty),
          matching: find.byType(DecoratedBox),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Réessayer'));
      expect(retries, 1);
    });

    testWidgets('état vide avec pastille d’icône', (tester) async {
      await pumpPlanche(
        tester,
        const PlancheEmpty(title: 'Vide', icon: PlancheIcons.creditcard),
      );
      expect(find.byIcon(PlancheIcons.creditcard), findsOneWidget);
    });
  });
}

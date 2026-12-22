import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planche_harness.dart';

const _sizes = [(320.0, 1.0), (320.0, 2.0), (375.0, 1.0), (375.0, 2.0)];

Widget _gallery() {
  final controller = TextEditingController(text: 'Fuite sous l’évier');
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      PlancheBigTitle(
        title: 'États des lieux de la résidence principale',
        trailing: PlancheStatusFilter<String>(
          options: const [
            PlancheFilterOption(
              value: 'all',
              label: 'Tous les statuts',
              count: 12,
            ),
            PlancheFilterOption(value: 'open', label: 'En cours', count: 4),
          ],
          selected: 'all',
          onSelected: (_) {},
        ),
      ),
      const PlancheBadgeRow(
        badges: [
          PlancheBadge(label: 'Entrée', tone: PlancheTone.ok),
          PlancheBadge(
            label: 'Brouillon très long pour tester',
            tone: PlancheTone.warning,
          ),
          PlancheBadge(label: 'Urgent', tone: PlancheTone.danger),
        ],
        trailing: Text('3 pièces'),
      ),
      const PlancheSectionHeader(
        title: 'Élément concerné',
        trailing: Text('2'),
      ),
      const PlancheKvrList(
        rows: [
          ('Loyer mensuel charges comprises', '450 000 FCFA'),
          ('Échéance', '5 de chaque mois'),
        ],
      ),
      PlancheRegister(
        children: [
          PlancheEntityCard(
            badges: const PlancheBadgeRow(
              badges: [PlancheBadge(label: 'Entrée', tone: PlancheTone.ok)],
            ),
            note: '12 éléments',
            title: 'T3 · 27 avenue Leclerc, Limeil-Brévannes',
            subtitle: 'Limeil-Brévannes',
            footLeft: 'Koffi Adjovi',
            footRight: '20 nov. 2026',
            onTap: () {},
          ),
          PlancheRegisterCard(
            onTap: () {},
            children: const [
              Text(
                'Fuite sous l’évier de la cuisine, le parquet commence à gonfler.',
              ),
              PlancheMeta(text: 'Cuisine', icon: PlancheIcons.location),
            ],
          ),
          const PlancheListItem(
            title: 'Plomberie Mobile',
            subtitle: 'Intervient sous 24 h',
            icon: PlancheIcons.wrench,
            chevron: true,
          ),
        ],
      ),
      const PlancheNote(
        text: 'Un incident peut être converti en intervention.',
      ),
      const PlancheKpiGrid(
        items: [
          PlancheKpi(label: 'Signalées', value: '4', tone: PlancheTone.warning),
          PlancheKpi(label: 'En cours', value: '6'),
          PlancheKpi(label: 'Taux de résolution moyen', value: '82 %'),
        ],
      ),
      PlancheFieldGroup(
        children: [
          PlancheField(
            label: 'Élément d’inspection',
            required: true,
            error: 'Ce champ est requis',
            child: PlancheSelectField(
              onTap: () {},
              invalid: true,
              icon: PlancheIcons.box,
            ),
          ),
          PlancheField(
            label: 'Description',
            stacked: true,
            child: PlancheTextInput(
              controller: controller,
              maxLines: 3,
              hint: 'Décrivez le problème',
            ),
          ),
        ],
      ),
      PlancheSearchField(
        controller: TextEditingController(),
        hint: 'Rechercher un incident…',
      ),
      PlancheSegments<int>(
        options: const [
          (0, 'Faible'),
          (1, 'Moyen'),
          (2, 'Élevé'),
          (3, 'Critique'),
        ],
        selected: 1,
        onSelected: (_) {},
        semanticLabel: 'Priorité',
      ),
      PlancheChipRow(
        chips: [
          PlancheChip(label: 'Plomberie', selected: true, onTap: () {}),
          PlancheChip(
            label: 'Urgent',
            selected: false,
            tone: PlancheTone.danger,
            onTap: () {},
          ),
        ],
      ),
      PlancheSwitchRow(
        label: 'Visible par le locataire',
        value: true,
        onChanged: (_) {},
      ),
      const PlancheTabs(
        labels: ['Liste', 'Statistiques'],
        selectedIndex: 0,
        onChanged: _noop,
      ),
      const PlancheSteps(count: 3, current: 2),
      const PlancheProgress(value: .56, semanticLabel: '14 demandes sur 25'),
      PlancheExpressBar(
        items: [
          PlancheExpressItem(
            icon: PlancheIcons.scan,
            label: 'Photo',
            onTap: () {},
          ),
          PlancheExpressItem(
            icon: PlancheIcons.mic,
            label: 'Dicter',
            onTap: () {},
          ),
          PlancheExpressItem(
            icon: PlancheIcons.undo,
            label: 'Dernier',
            onTap: () {},
          ),
        ],
        message: 'Élément et priorité proposés.',
        onUndo: () {},
      ),
      const PlancheEmpty(
        title: 'Aucun incident trouvé',
        message: 'Changez de filtre ou signalez un nouvel incident.',
      ),
    ],
  );
}

void _noop(int _) {}

void main() {
  for (final (width, scale) in _sizes) {
    testWidgets('galerie sans débordement à $width px, texte ×$scale', (
      tester,
    ) async {
      await pumpPlanche(tester, _gallery(), width: width, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.text('Aucun incident trouvé'), findsOneWidget);
    });
  }

  testWidgets('badge : séparateur entre statuts, ton sur photo', (
    tester,
  ) async {
    await pumpPlanche(
      tester,
      const Column(
        children: [
          PlancheBadgeRow(
            badges: [
              PlancheBadge(label: 'A', tone: PlancheTone.ok),
              PlancheBadge(label: 'B'),
              PlancheBadge(label: 'C', onImage: true),
            ],
          ),
        ],
      ),
    );
    expect(find.text('·'), findsNWidgets(2));
    final a = tester.widget<Text>(find.text('A'));
    expect(a.style?.color, PlancheColors.okDark);
    expect(
      find.byWidgetPredicate(
        (w) => w is Container && w.constraints?.maxHeight == 22,
      ),
      findsOneWidget,
    );
  });

  testWidgets('kvr : libellé, valeur, filet sauf dernière ligne', (
    tester,
  ) async {
    await pumpPlanche(
      tester,
      const PlancheKvrList(
        rows: [('Loyer', '450 000 FCFA'), ('Statut', 'Actif')],
      ),
    );
    expect(find.text('Loyer'), findsOneWidget);
    expect(find.text('450 000 FCFA'), findsOneWidget);
    final boxes = tester
        .widgetList<Container>(find.byType(Container))
        .where(
          (c) =>
              c.decoration is BoxDecoration &&
              (c.decoration! as BoxDecoration).border != null,
        );
    expect(boxes.length, 1);
  });

  testWidgets('section : titre en en-tête sémantique et filet', (tester) async {
    await pumpPlanche(
      tester,
      const PlancheSectionHeader(title: 'Tâches correctives'),
    );
    expect(find.bySemanticsLabel('Tâches correctives'), findsOneWidget);
  });

  testWidgets('filtre de statut : ouvre le menu, effectifs, choix', (
    tester,
  ) async {
    String? picked;
    await pumpPlanche(
      tester,
      PlancheStatusFilter<String>(
        options: const [
          PlancheFilterOption(value: 'all', label: 'Tous', count: 9),
          PlancheFilterOption(value: 'open', label: 'Ouverts', count: 4),
        ],
        selected: 'all',
        isSet: false,
        onSelected: (value) => picked = value,
      ),
    );
    expect(find.text('Tous'), findsOneWidget);
    await tester.tap(find.text('Tous'));
    await tester.pumpAndSettle();
    expect(find.text('9'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    await tester.tap(find.text('Ouverts'));
    await tester.pumpAndSettle();
    expect(picked, 'open');
  });

  testWidgets('en-tête de détail : titre centré, retour, actions', (
    tester,
  ) async {
    var back = 0;
    var tapped = 0;
    await pumpPlancheScreen(
      tester,
      Scaffold(
        body: PlancheDetailHeader(
          title: 'Fuite sous l’évier de la cuisine très longue',
          onBack: () => back++,
          actions: [
            PlancheHeaderAction(
              icon: PlancheIcons.plus,
              tooltip: 'Créer',
              accent: true,
              onPressed: () => tapped++,
            ),
            PlancheHeaderAction(
              icon: PlancheIcons.moreVertical,
              tooltip: 'Actions',
              onPressed: () => tapped += 10,
            ),
          ],
        ),
      ),
      textScale: 2,
    );
    await tester.tap(find.byTooltip('Retour'));
    await tester.tap(find.byTooltip('Créer'));
    await tester.tap(find.byTooltip('Actions'));
    expect(back, 1);
    expect(tapped, 11);
    expect(tester.takeException(), isNull);
  });

  testWidgets('en-tête de liste : identité, anneau, actions, menu', (
    tester,
  ) async {
    var opened = 0;
    await pumpPlancheScreen(
      tester,
      Scaffold(
        body: PlancheListHeader(
          name: 'Koffi Adjovi',
          subtitle: 'Agence Mandat Sud',
          initials: 'KA',
          progress: .63,
          bell: null,
          onOpenMenu: () => opened++,
          actions: [
            PlancheHeaderAction(
              icon: PlancheIcons.plus,
              tooltip: 'Nouvel état des lieux',
              accent: true,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    expect(find.text('KA'), findsOneWidget);
    expect(find.text('Agence Mandat Sud'), findsOneWidget);
    await tester.tap(find.text('Koffi Adjovi'));
    expect(opened, 1);
    expect(find.byTooltip('Nouvel état des lieux'), findsOneWidget);
  });

  testWidgets('dock : une, deux et trois actions, désactivé, compteur', (
    tester,
  ) async {
    var primary = 0;
    var start = 0;
    var end = 0;
    Widget screen(PlancheDock dock) => PlanchePage(
      header: const PlancheDetailHeader(title: 'Test'),
      body: PlancheScroll(hasDock: true, children: const [Text('corps')]),
      dock: dock,
    );
    await pumpPlancheScreen(
      tester,
      screen(
        PlancheDock(
          primary: PlancheDockButton.primary(
            label: 'Signaler l’incident',
            onPressed: () => primary++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Signaler l’incident'));
    expect(primary, 1);

    await pumpPlancheScreen(
      tester,
      screen(
        PlancheDock(
          start: [
            PlancheDockButton.text(
              label: 'Modifier',
              icon: PlancheIcons.edit,
              onPressed: () => start++,
            ),
          ],
          primary: PlancheDockButton.primary(
            label: 'Clôturer',
            onPressed: () => primary++,
          ),
          end: [
            PlancheDockButton.text(
              label: 'Supprimer',
              icon: PlancheIcons.trash,
              danger: true,
              onPressed: () => end++,
            ),
          ],
        ),
      ),
      textScale: 2,
    );
    await tester.tap(find.text('Modifier'));
    await tester.tap(find.text('Supprimer'));
    await tester.tap(find.text('Clôturer'));
    expect((start, end, primary), (1, 1, 2));
    expect(tester.takeException(), isNull);

    await pumpPlancheScreen(
      tester,
      screen(
        const PlancheDock(
          lead: PlancheDockCounter(value: '2', label: 'champs requis'),
          primary: PlancheDockButton.primary(
            label: 'Enregistrer',
            onPressed: null,
          ),
        ),
      ),
    );
    expect(find.text('champs requis'), findsOneWidget);
    await tester.tap(find.text('Enregistrer'), warnIfMissed: false);
    expect(primary, 2);
  });

  testWidgets('dock : action texte seule devient une pilule', (tester) async {
    var tapped = 0;
    await pumpPlancheScreen(
      tester,
      PlanchePage(
        header: const PlancheDetailHeader(title: 'Test'),
        body: const SizedBox.shrink(),
        dock: PlancheDock(
          start: [
            PlancheDockButton.text(label: 'Fermer', onPressed: () => tapped++),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Fermer'));
    expect(tapped, 1);
  });

  testWidgets('boîte de confirmation : confirmer, annuler, variante texte', (
    tester,
  ) async {
    bool? result;
    await pumpPlanche(
      tester,
      Builder(
        builder: (context) => Column(
          children: [
            TextButton(
              onPressed: () async => result = await confirmPlancheDialog(
                context,
                title: 'Confirmation',
                message:
                    'Supprimer cet incident ? Cette action est irréversible.',
                confirmLabel: 'Oui, supprimer',
                destructive: true,
              ),
              child: const Text('ouvrir'),
            ),
            TextButton(
              onPressed: () async => result = await confirmPlancheDialog(
                context,
                title: 'Archiver',
                message: 'Archiver ce contrat ?',
                confirmLabel: 'Archiver',
                textActions: true,
              ),
              child: const Text('ouvrir texte'),
            ),
          ],
        ),
      ),
      textScale: 2,
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmation'), findsOneWidget);
    await tester.tap(find.text('Oui, supprimer'));
    await tester.pumpAndSettle();
    expect(result, isTrue);

    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(result, isFalse);

    await tester.tap(find.text('ouvrir texte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archiver').last);
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('feuille détachée : marges, options, coche, choix', (
    tester,
  ) async {
    int? picked;
    await pumpPlanche(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => picked = await showPlancheSheet<int>(
            context,
            builder: (sheetContext) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PlancheSheetTitle('Niveau de priorité'),
                PlancheSheetOption(
                  label: 'Faible',
                  icon: PlancheIcons.flagFill,
                  showCheck: true,
                  onTap: () => Navigator.pop(sheetContext, 0),
                ),
                PlancheSheetOption(
                  label: 'Élevé',
                  sub: 'À traiter aujourd’hui',
                  icon: PlancheIcons.flagFill,
                  selected: true,
                  onTap: () => Navigator.pop(sheetContext, 2),
                ),
              ],
            ),
          ),
          child: const Text('ouvrir'),
        ),
      ),
      textScale: 2,
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Niveau de priorité'), findsOneWidget);
    final rect = tester.getRect(find.byType(ClipRRect).last);
    expect(rect.left, 10);
    expect(rect.right, 310);
    expect(rect.bottom, 1400 - 18);
    await tester.tap(find.text('Élevé'));
    await tester.pumpAndSettle();
    expect(picked, 2);
  });

  testWidgets('toast : message affiché, rouge en erreur', (tester) async {
    await pumpPlancheScreen(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showPlancheToast(context, 'Incident signalé avec succès'),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Incident signalé avec succès'), findsOneWidget);
  });

  testWidgets('champs : saisie, erreur, segments, puces, interrupteur', (
    tester,
  ) async {
    final controller = TextEditingController();
    var segment = 0;
    var chip = false;
    var on = false;
    var checked = false;
    await pumpPlanche(
      tester,
      StatefulBuilder(
        builder: (context, setState) => Column(
          children: [
            PlancheTextInput(
              controller: controller,
              boxed: true,
              hint: 'Ex. 450000',
              invalid: true,
            ),
            PlancheSegments<int>(
              options: const [(0, 'A'), (1, 'B')],
              selected: segment,
              onSelected: (v) => setState(() => segment = v),
              semanticLabel: 'Choix',
            ),
            PlancheChip(
              label: 'Plomberie',
              selected: chip,
              onTap: () => setState(() => chip = !chip),
            ),
            PlancheSwitch(
              value: on,
              onChanged: (v) => setState(() => on = v),
              semanticLabel: 'Auto',
            ),
            PlancheCheck(
              value: checked,
              onChanged: (v) => setState(() => checked = v),
              semanticLabel: 'Fait',
            ),
          ],
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '120000');
    expect(controller.text, '120000');
    await tester.tap(find.text('B'));
    await tester.tap(find.text('Plomberie'));
    await tester.tap(find.bySemanticsLabel('Auto'));
    await tester.tap(find.bySemanticsLabel('Fait'));
    await tester.pump();
    expect((segment, chip, on, checked), (1, true, true, true));
  });

  testWidgets('select : texte indicatif puis valeur', (tester) async {
    var taps = 0;
    await pumpPlanche(
      tester,
      Column(
        children: [
          PlancheSelectField(
            onTap: () => taps++,
            placeholder: 'Niveau de priorité',
          ),
          PlancheSelectField(onTap: () => taps++, value: 'Moyen'),
        ],
      ),
    );
    expect(find.text('Niveau de priorité'), findsOneWidget);
    await tester.tap(find.text('Moyen'));
    expect(taps, 1);
  });

  testWidgets('onglets : choix par index', (tester) async {
    var index = 0;
    await pumpPlanche(
      tester,
      StatefulBuilder(
        builder: (context, setState) => PlancheTabs(
          labels: const ['Liste', 'Statistiques'],
          selectedIndex: index,
          onChanged: (i) => setState(() => index = i),
        ),
      ),
    );
    await tester.tap(find.text('Statistiques'));
    await tester.pump();
    expect(index, 1);
  });

  testWidgets('barre express : action, message, annulation', (tester) async {
    var go = 0;
    var undo = 0;
    await pumpPlanche(
      tester,
      PlancheExpressBar(
        items: [
          PlancheExpressItem(
            icon: PlancheIcons.mic,
            label: 'Dicter',
            onTap: () => go++,
          ),
        ],
        message: 'Message mis en forme.',
        onUndo: () => undo++,
      ),
    );
    await tester.tap(find.text('Dicter'));
    await tester.tap(find.text('Annuler'));
    expect((go, undo), (1, 1));
  });

  testWidgets('vignette et avatar : rendu sans image', (tester) async {
    await pumpPlanche(
      tester,
      const Row(
        children: [
          PlancheThumb(),
          PlancheThumb(size: 80),
          PlancheAvatar(initials: 'JD'),
          PlancheAvatar(initials: 'JD', small: true),
        ],
      ),
      width: 320,
      textScale: 2,
    );
    expect(find.text('JD'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}

import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planche_harness.dart';

Widget _everything(TextEditingController controller) => PlancheScaffold(
  title: 'Éditer mon profil et mes préférences',
  dock: PlancheDock(
    leading: [PlancheTextButton(label: 'Annuler', onPressed: () {})],
    primary: PlancheButton(
      label: 'Enregistrer les modifications',
      icon: PlancheIcons.checkmarkCircle,
      onPressed: () {},
    ),
  ),
  children: [
    const PlancheKpiGroup(
      items: [
        PlancheKpi(
          label: 'Payé en 2026',
          value: '184 392,47 €',
          tone: PlancheTone.ok,
        ),
        PlancheKpi(
          label: 'En retard',
          value: '98 275,19 €',
          tone: PlancheTone.danger,
        ),
      ],
    ),
    PlancheSectionHeader(
      title: 'Mes espaces',
      action: PlancheTextButton(
        label: 'Changer',
        small: true,
        icon: PlancheIcons.chevronRight,
        onPressed: () {},
      ),
    ),
    PlancheList(
      children: [
        PlancheRow(
          title: 'Agence Mandat Sud',
          subtitle: 'Espace professionnel · Administrateur',
          icon: PlancheIcons.building2Fill,
          badge: const PlancheBadge(label: 'Vérifié', tone: PlancheTone.ok),
          onTap: () {},
        ),
        PlancheRow(
          title: 'Notifications par e-mail et par notification push',
          subtitle: 'E-mail et notifications push',
          icon: PlancheIcons.bell,
          switchValue: true,
          onSwitchChanged: (_) {},
        ),
        PlancheRow(
          title: 'Supprimer mon compte',
          subtitle: 'Action irréversible',
          icon: PlancheIcons.trash,
          danger: true,
          onTap: () {},
        ),
      ],
    ),
    PlancheFieldGroup(
      children: [
        PlancheField(
          label: 'Nom complet',
          placeholder: 'Prénom et nom',
          isRequired: true,
          controller: controller,
        ),
        const PlancheField(
          label: 'Mot de passe actuel',
          placeholder: 'Votre mot de passe',
          obscure: true,
          error: 'Mot de passe requis, 12 caractères minimum.',
        ),
        PlancheSelectField<String>(
          label: 'Langue',
          placeholder: 'Choisir une langue',
          selected: 'fr',
          options: const [PlancheOption(value: 'fr', label: 'Français')],
          onSelected: (_) {},
        ),
      ],
    ),
    const PlancheField(
      label: 'Message à l’agence',
      placeholder: 'Décrivez votre demande',
      multiline: true,
      helper: 'Votre identité apparaît dans les messages.',
    ),
    PlancheSearchField(
      controller: controller,
      placeholder: 'Rechercher un locataire…',
    ),
    PlancheSegments<int>(
      label: 'Période',
      options: const [(0, 'Mois'), (1, 'Trim.'), (2, 'Année')],
      selected: 0,
      onSelected: (_) {},
    ),
    PlancheChipRow(
      chips: [
        PlancheChip(label: 'Tous', selected: true, onTap: () {}),
        PlancheChip(label: 'En location', selected: false, onTap: () {}),
      ],
    ),
    const PlancheKeyValueList(
      rows: [
        PlancheKeyValue(label: 'Mode de paiement', value: 'Prélèvement SEPA'),
        PlancheKeyValue(label: 'Initié le', value: '20 nov. 2026'),
      ],
    ),
    const PlancheNote(
      text: 'Changer d’e-mail ou de téléphone demande votre mot de passe.',
      icon: PlancheIcons.infoCircle,
    ),
    const PlancheCard(child: PlancheNote(text: 'Dans une carte')),
    const PlancheEmpty(
      title: 'Aucun paiement',
      message: 'Aucun paiement ne correspond à ce filtre.',
    ),
    PlancheErrorState(message: 'Chargement impossible.', onRetry: () {}),
  ],
);

void main() {
  for (final width in [375.0, 320.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'écran complet à ${width.toInt()} px, texte ${(scale * 100).toInt()} % : aucun débordement',
        (tester) async {
          final controller = TextEditingController();
          addTearDown(controller.dispose);
          await pumpScreen(
            tester,
            _everything(controller),
            width: width,
            height: 700,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          final scroll = find.byType(SingleChildScrollView).first;
          for (var i = 0; i < 12; i++) {
            await tester.drag(scroll, const Offset(0, -400));
            await tester.pump();
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }

  testWidgets('chaque cible tactile mesure au moins 44 px', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pumpScreen(tester, _everything(controller), width: 375, height: 2400);
    final tappables = find.byType(PlancheTappable);
    expect(tappables, findsWidgets);
    for (final element in tappables.evaluate()) {
      final box = element.renderObject! as RenderBox;
      if (!box.hasSize) continue;
      final widget = element.widget as PlancheTappable;
      if (widget.minHeight == 0) continue;
      expect(box.size.height, greaterThanOrEqualTo(44));
    }
  });
}

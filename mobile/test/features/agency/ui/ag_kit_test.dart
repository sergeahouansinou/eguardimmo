import 'package:eguardimmo/features/agency/org_ui/ag_badge.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_buttons.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_dock.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_empty.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_express_bar.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_fields.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_page.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_reg.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_search.dart';
import 'package:eguardimmo/features/agency/org_ui/ag_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _sample(TextEditingController controller) => MaterialApp(
  home: AgPage(
    title: 'Nouveau collaborateur',
    dock: AgDock(
      primary: AgButton(label: 'Envoyer l’invitation', onPressed: () {}),
      trailing: [AgTextButton(label: 'Retour', onPressed: () {})],
    ),
    children: [
      AgExpressBar(
        actions: [
          AgExpressAction(
            icon: AgIcons.person,
            label: 'Contacts',
            onTap: () {},
          ),
          AgExpressAction(icon: AgIcons.plus, label: 'Coller', onTap: () {}),
        ],
        message: 'Repris du carnet d’adresses.',
        onUndo: () {},
      ),
      AgFieldSet(
        children: [
          AgFieldRow(
            label: 'Prénom',
            required: true,
            error: 'Le prénom est obligatoire.',
            child: AgTextInput(
              controller: controller,
              placeholder: 'Ex : Thomas',
              semanticLabel: 'Prénom',
              invalid: true,
            ),
          ),
          AgFieldRow(
            label: 'Rôle',
            child: AgPickerField(
              semanticLabel: 'Choisir un rôle',
              value: null,
              placeholder: 'Sélectionner un rôle',
              onTap: () {},
            ),
          ),
        ],
      ),
      const AgSection(title: 'Accès'),
      AgReg(
        children: [
          const AgBadges(
            badges: [
              AgBadge(label: 'Actif', tone: AgTone.ok),
              AgBadge(label: 'Titulaire'),
            ],
          ),
          const AgKv(label: 'Périmètre', value: 'Tous les biens'),
        ],
      ),
      AgSegments<int>(
        options: const [(0, 'Aucun'), (1, 'Gestionnaire'), (2, 'Comptable')],
        selected: 1,
        onSelected: (_) {},
        semanticLabel: 'Base',
      ),
      AgSearchField(
        controller: controller,
        placeholder: 'Rechercher',
        onChanged: (_) {},
      ),
      const AgEmpty(
        title: 'Aucune agence trouvée',
        message: 'Modifiez la recherche.',
      ),
    ],
  ),
);

void main() {
  for (final width in [320.0, 375.0]) {
    testWidgets('le socle ne déborde pas à $width px, texte à 200 %', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_sample(controller));
      expect(tester.takeException(), isNull);
      expect(find.text('Envoyer l’invitation'), findsOneWidget);
    });
  }
}

import 'dart:io';

import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/kit/kit_buttons.dart';
import 'package:eguardimmo/features/agency/kit/kit_controls.dart';
import 'package:eguardimmo/features/agency/kit/kit_dock.dart';
import 'package:eguardimmo/features/agency/kit/kit_fields.dart';
import 'package:eguardimmo/features/agency/kit/kit_frame.dart';
import 'package:eguardimmo/features/agency/kit/kit_sections.dart';
import 'package:eguardimmo/features/agency/kit/kit_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/render_png.dart';

void main() {
  testWidgets('le kit se rend sans débordement à 402 px', (tester) async {
    await loadAppFonts();
    tester.view.physicalSize = const Size(804, 1748);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    final first = TextEditingController();
    final last = TextEditingController();
    addTearDown(first.dispose);
    addTearDown(last.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RepaintBoundary(
          key: key,
          child: KitScreen(
            title: 'Nouveau locataire',
            dock: const KitDock(primaryLabel: 'Ajouter le locataire'),
            body: KitList(
              children: [
                KitQuickFill(
                  actions: [
                    (KitIcons.camera, 'Scanner la pièce', () {}),
                    (KitIcons.person, 'Contacts', () {}),
                    (KitIcons.file, 'Coller un texte', () {}),
                  ],
                ),
                KitSegments<int>(
                  label: 'Type',
                  options: const [(0, 'Particulier'), (1, 'Société')],
                  selected: 0,
                  onSelected: (_) {},
                ),
                const KitSection(title: 'Identité'),
                KitFieldGroup(
                  children: [
                    KitFieldPair(
                      leftLabel: 'Prénom',
                      left: KitTextField(
                        controller: first,
                        hint: 'Prénom du locataire',
                      ),
                      rightLabel: 'Nom',
                      rightRequired: true,
                      right: KitTextField(
                        controller: last,
                        hint: 'Nom du locataire',
                      ),
                    ),
                    KitFieldRow(
                      label: 'Date de naissance',
                      child: KitTextField(
                        controller: first,
                        hint: 'jj/mm/aaaa',
                      ),
                    ),
                  ],
                ),
                KitSwitchRow(
                  title: 'Inviter à l’espace locataire',
                  subtitle: 'Quittances, paiements et documents en ligne',
                  icon: KitIcons.mail,
                  value: true,
                  onChanged: (_) {},
                ),
                KitButton(label: 'Bouton plein', onPressed: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    const sortie =
        '/private/tmp/claude-501/s/221759063909/scratchpad/shots/kit_probe.png';
    if (File(sortie).parent.existsSync()) await savePng(tester, key, sortie);
  });
}

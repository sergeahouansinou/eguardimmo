
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planche_harness.dart';

Widget _opener(
  Future<Object?> Function(BuildContext context) open, {
  String label = 'Ouvrir',
}) => Builder(
  builder: (context) =>
      PlancheTextButton(label: label, onPressed: () => open(context)),
);

void main() {
  group('feuille', () {
    testWidgets('titre, options, coche et valeur renvoyée', (tester) async {
      String? result;
      await pumpPlanche(
        tester,
        _opener((context) async {
          result = await showPlancheSheet<String>(
            context,
            title: 'Apparence',
            subtitle: 'Choisissez un mode',
            builder: (sheet) => Column(
              children: [
                PlancheSheetOption(
                  label: 'Clair',
                  icon: PlancheIcons.sunMax,
                  selected: true,
                  onTap: () => Navigator.of(sheet).pop('clair'),
                ),
                PlancheSheetOption(
                  label: 'Fermer',
                  icon: PlancheIcons.xmark,
                  tone: PlancheTone.neutral,
                  onTap: () => Navigator.of(sheet).pop('fermer'),
                ),
              ],
            ),
          );
          return result;
        }),
      );
      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();
      expect(find.text('Apparence'), findsOneWidget);
      expect(find.text('Choisissez un mode'), findsOneWidget);
      expect(find.byIcon(PlancheIcons.checkmark), findsOneWidget);
      expect(
        tester.getSize(find.byType(PlancheSheetOption).first).height,
        greaterThanOrEqualTo(52),
      );
      await tester.tap(find.text('Clair'));
      await tester.pumpAndSettle();
      expect(result, 'clair');
      expect(find.text('Apparence'), findsNothing);
    });

    testWidgets('corps .sp : marges et espacement', (tester) async {
      await pumpPlanche(
        tester,
        const PlancheSheetPanel(children: [Text('A'), Text('B')]),
      );
      final a = tester.getRect(find.text('A'));
      final b = tester.getRect(find.text('B'));
      expect(a.left, 32);
      expect(b.top - a.bottom, 12);
    });
  });

  group('dialogue', () {
    testWidgets('titre à icône, message et actions à droite', (tester) async {
      await pumpPlanche(
        tester,
        _opener(
          (context) => showPlancheDialog<void>(
            context,
            title: 'Attention',
            icon: PlancheIcons.exclamationmarkTriangleFill,
            message: 'Vous allez vous déconnecter.',
            actions: [
              Builder(
                builder: (dialog) => PlancheTextButton(
                  label: 'Compris',
                  onPressed: () => Navigator.of(dialog).pop(),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();
      expect(find.text('Attention'), findsOneWidget);
      expect(find.text('Vous allez vous déconnecter.'), findsOneWidget);
      expect(
        find.byIcon(PlancheIcons.exclamationmarkTriangleFill),
        findsOneWidget,
      );
      final dialog = tester.getRect(
        find
            .descendant(
              of: find.byType(Dialog),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(dialog.left, 24);
      expect(dialog.right, 375 - 24);
      expect(tester.getRect(find.text('Compris')).right, lessThan(375 - 24));
      final barrier = tester.widget<ModalBarrier>(
        find.byType(ModalBarrier).last,
      );
      expect(barrier.color, PlancheColors.scrim);
      await tester.tap(find.text('Compris'));
      await tester.pumpAndSettle();
      expect(find.text('Attention'), findsNothing);
    });

    for (final (choix, attendu) in [('Oui, continuer', true), ('Non', false)]) {
      testWidgets('confirmation : « $choix » renvoie $attendu', (tester) async {
        bool? result;
        await pumpPlanche(
          tester,
          _opener((context) async {
            result = await showPlancheConfirm(
              context,
              title: 'Attention',
              message: 'Voulez-vous continuer ?',
              confirmLabel: 'Oui, continuer',
            );
            return result;
          }),
        );
        await tester.tap(find.text('Ouvrir'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(choix));
        await tester.pumpAndSettle();
        expect(result, attendu);
      });
    }

    testWidgets('confirmation : fermer le voile équivaut à refuser', (
      tester,
    ) async {
      bool? result;
      await pumpPlanche(
        tester,
        _opener((context) async {
          result = await showPlancheConfirm(
            context,
            title: 'Attention',
            message: 'Voulez-vous continuer ?',
            confirmLabel: 'Oui',
          );
          return result;
        }),
      );
      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets('texte à 200 % à 320 px : aucun débordement', (tester) async {
      await pumpPlanche(
        tester,
        _opener(
          (context) => showPlancheDialog<void>(
            context,
            title: 'Supprimer mon compte définitivement',
            message: 'Cette action est irréversible.',
            icon: PlancheIcons.trash,
            actions: const [
              PlancheTextButton(label: 'Annuler', onPressed: null),
              PlancheTextButton(label: 'Oui, supprimer', onPressed: null),
            ],
          ),
        ),
        width: 320,
        textScale: 2,
      );
      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('message bref', () {
    testWidgets('bandeau nuit, puis rouge en avertissement', (tester) async {
      await pumpPlanche(
        tester,
        Builder(
          builder: (context) => Column(
            children: [
              PlancheTextButton(
                label: 'ok',
                onPressed: () => showPlancheToast(context, 'Profil enregistré'),
              ),
              PlancheTextButton(
                label: 'ko',
                onPressed: () =>
                    showPlancheToast(context, 'Échec', warning: true),
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('ok'));
      await tester.pumpAndSettle();
      expect(find.text('Profil enregistré'), findsOneWidget);
      var bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.backgroundColor, PlancheColors.toast);
      expect(bar.showCloseIcon, isFalse);
      await tester.tap(find.text('ko'));
      await tester.pumpAndSettle();
      bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.backgroundColor, PlancheColors.error);
      expect(find.text('Profil enregistré'), findsNothing);
      expect(
        tester
            .getRect(
              find
                  .descendant(
                    of: find.byType(SnackBar),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .left,
        PlancheLayout.edge,
      );
    });
  });

  group('pied flottant', () {
    Widget dock(PlancheDock d) =>
        Align(alignment: Alignment.bottomCenter, child: d);

    testWidgets('une seule action : sans cadre ni verre', (tester) async {
      await pumpScreen(
        tester,
        dock(
          PlancheDock(
            primary: PlancheButton(label: 'Continuer', onPressed: () {}),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Continuer'), findsOneWidget);
      expect(tester.getSize(find.byType(PlancheButton)).width, 375);
    });

    testWidgets('deux actions : verre, secondaire à gauche du bouton', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        dock(
          PlancheDock(
            leading: [PlancheTextButton(label: 'Annuler', onPressed: () {})],
            primary: PlancheButton(label: 'Enregistrer', onPressed: () {}),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
      final cancel = tester.getRect(find.text('Annuler'));
      final save = tester.getRect(find.text('Enregistrer'));
      expect(cancel.right, lessThan(save.left));
      expect(
        tester.getSize(find.byType(PlancheDock)).height,
        greaterThanOrEqualTo(50),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('trois actions : gauche, centre, droite (refus)', (
      tester,
    ) async {
      final taps = <String>[];
      await pumpScreen(
        tester,
        dock(
          PlancheDock(
            leading: [
              PlancheTextButton(
                label: 'Étape précédente',
                icon: PlancheIcons.chevronBack,
                onPressed: () => taps.add('precedent'),
              ),
            ],
            primary: PlancheButton(
              label: 'Confirmer',
              icon: PlancheIcons.checkmark,
              onPressed: () => taps.add('confirmer'),
            ),
            trailing: [
              PlancheTextButton(
                label: 'Refuser',
                tone: PlancheTextTone.danger,
                onPressed: () => taps.add('refuser'),
              ),
            ],
          ),
        ),
      );
      final a = tester.getRect(find.text('Étape précédente')).center.dx;
      final b = tester.getRect(find.text('Confirmer')).center.dx;
      final c = tester.getRect(find.text('Refuser')).center.dx;
      expect(a, lessThan(b));
      expect(b, lessThan(c));
      expect(find.byIcon(PlancheIcons.checkmark), findsNothing);
      for (final label in ['Étape précédente', 'Confirmer', 'Refuser']) {
        await tester.tap(find.text(label));
      }
      expect(taps, ['precedent', 'confirmer', 'refuser']);
      expect(tester.widget<Text>(find.text('Confirmer')).style!.fontSize, 13);
      expect(
        tester.widget<Text>(find.text('Refuser')).style!.color,
        PlancheColors.error,
      );
    });

    testWidgets('bouton principal désactivé : gris plein, sans opacité', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        dock(
          PlancheDock(
            leading: [PlancheTextButton(label: 'Annuler', onPressed: () {})],
            primary: const PlancheButton(label: 'Enregistrer', onPressed: null),
          ),
        ),
      );
      final pill = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(PlancheButton),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (pill.decoration! as BoxDecoration).color,
        PlancheColors.disabledFill,
      );
      expect(
        tester.widget<Text>(find.text('Enregistrer')).style!.color,
        PlancheColors.disabledText,
      );
    });

    testWidgets('action secondaire seule : capsule cerclée', (tester) async {
      await pumpScreen(
        tester,
        dock(
          PlancheDock(
            leading: [PlancheGhostButton(label: 'Fermer', onPressed: () {})],
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.getSize(find.byType(PlancheGhostButton)).width, 375);
    });

    testWidgets('note à gauche du bouton', (tester) async {
      await pumpScreen(
        tester,
        dock(
          PlancheDock(
            note: '2 champs requis',
            noteIsError: true,
            primary: PlancheButton(label: 'Envoyer', onPressed: () {}),
          ),
        ),
      );
      expect(
        tester.getRect(find.text('2 champs requis')).right,
        lessThan(tester.getRect(find.text('Envoyer')).left),
      );
    });

    for (final width in [375.0, 320.0]) {
      testWidgets(
        'trois actions à ${width.toInt()} px, texte 200 % : aucun débordement',
        (tester) async {
          await pumpScreen(
            tester,
            dock(
              PlancheDock(
                leading: [
                  PlancheTextButton(label: 'Précédent', onPressed: () {}),
                ],
                primary: PlancheButton(label: 'Confirmer', onPressed: () {}),
                trailing: [
                  PlancheTextButton(
                    label: 'Refuser',
                    tone: PlancheTextTone.danger,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            width: width,
            textScale: 2,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('écran', () {
    testWidgets('en-tête, corps défilant à 26 px, pied et retour', (
      tester,
    ) async {
      var backs = 0;
      await pumpScreen(
        tester,
        PlancheScaffold(
          title: 'Éditer mon profil',
          onBack: () => backs++,
          dock: PlancheDock(
            leading: [PlancheTextButton(label: 'Annuler', onPressed: () {})],
            primary: PlancheButton(label: 'Enregistrer', onPressed: () {}),
          ),
          children: [
            const PlancheSectionHeader(title: 'Informations'),
            const PlancheList(children: [PlancheRow(title: 'E-mail')]),
            for (var i = 0; i < 20; i++) Text('Ligne $i'),
          ],
        ),
      );
      expect(find.text('Éditer mon profil'), findsOneWidget);
      expect(tester.getRect(find.byType(PlancheList)).left, 26);
      expect(tester.getRect(find.byType(PlancheDock)).left, 26);
      expect(
        tester.getRect(find.byType(PlancheDock)).bottom,
        lessThanOrEqualTo(800 - 12),
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pump();
      final last = tester.getRect(find.text('Ligne 19'));
      expect(
        last.bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PlancheDock)).top),
      );
      await tester.tap(find.byTooltip('Retour'));
      expect(backs, 1);
    });

    testWidgets('sans pied : pas de réserve de 88 px', (tester) async {
      await pumpScreen(
        tester,
        const PlancheScaffold(title: 'Sécurité', children: [Text('Contenu')]),
      );
      expect(find.byType(PlancheDock), findsNothing);
      expect(
        PlancheScaffold.bottomSpace(
          tester.element(find.text('Contenu')),
          hasDock: false,
        ),
        16,
      );
    });

    testWidgets('actualisation par tirage', (tester) async {
      var refreshed = 0;
      await pumpScreen(
        tester,
        PlancheScaffold(
          title: 'Paiements',
          onRefresh: () async => refreshed++,
          children: const [Text('Contenu')],
        ),
      );
      await tester.fling(find.text('Contenu'), const Offset(0, 400), 1000);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(refreshed, 1);
    });
  });
}

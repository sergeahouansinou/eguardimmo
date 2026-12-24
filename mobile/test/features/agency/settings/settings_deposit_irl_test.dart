import 'package:eguardimmo/features/agency/org_ui/ag_fields.dart';
import 'package:eguardimmo/features/agency/settings/screens/deposit_screen.dart';
import 'package:eguardimmo/features/agency/settings/screens/irl_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'settings_harness.dart';

void main() {
  Future<SettingsApp> pump(
    WidgetTester tester,
    Widget screen, {
    SettingsBackend? backend,
    double textScale = 1,
    Size size = const Size(390, 844),
  }) => pumpSettings(
    tester,
    screen: screen,
    backend: backend,
    textScale: textScale,
    size: size,
  );

  group('dépôt de garantie 177', () {
    testWidgets('affiche le plafond et l\'exemple chiffré', (tester) async {
      await pump(tester, const DepositScreen());
      expect(find.text('1 mois (bail nu)'), findsOneWidget);
      expect(find.text('2 mois (bail meublé)'), findsOneWidget);
      expect(find.text('Dépôt maximal'), findsOneWidget);
      expect(find.text('850,00\u00a0€'), findsWidgets);
      expect(find.text('85,00\u00a0€'), findsOneWidget);
    });

    testWidgets('l\'exemple suit le plafond et le taux saisis', (tester) async {
      await pump(tester, const DepositScreen());
      await tapText(tester, '2 mois (bail meublé)');
      await typeIn(tester, '% par mois de retard', '5,5');
      expect(find.text('1\u202f700,00\u00a0€'), findsOneWidget);
      expect(find.text('46,75\u00a0€'), findsOneWidget);
    });

    testWidgets('sauvegarde les délais et la pénalité', (tester) async {
      final app = await pump(tester, const DepositScreen());
      await tapText(tester, '2 mois (bail meublé)');
      await typeIn(tester, 'Jours (logement en bon état)', '25');
      await typeIn(tester, 'Jours (dégradations constatées)', '45');
      await typeIn(tester, '% par mois de retard', '7,5');
      await save(tester);
      expect(app.put('deposit').body, {
        'cap_months': 2,
        'return_days_compliant': 25,
        'return_days_damaged': 45,
        'late_penalty_basis_points': 750,
      });
      expect(
        find.text('Paramètres dépôt de garantie sauvegardés'),
        findsOneWidget,
      );
    });

    testWidgets('refuse les champs vides ou nuls', (tester) async {
      final app = await pump(tester, const DepositScreen());
      await typeIn(tester, 'Jours (logement en bon état)', '0');
      await typeIn(tester, 'Jours (dégradations constatées)', '');
      await typeIn(tester, '% par mois de retard', '120');
      await save(tester);
      expect(app.writes(), isEmpty);
      expect(find.text('Champ requis'), findsNWidgets(3));
      expect(find.text('3 champs à corriger.'), findsOneWidget);
    });

    testWidgets('rôle sans droit d\'écriture : lecture seule', (tester) async {
      final app = await pump(
        tester,
        const DepositScreen(),
        backend: SettingsBackend(roles: 'organization/roles_manager'),
      );
      await tester.tap(find.text('Sauvegarder'));
      await tester.pumpAndSettle();
      expect(app.writes(), isEmpty);
    });

    for (final size in [const Size(375, 812), const Size(320, 640)]) {
      testWidgets('sans débordement à ${size.width.toInt()} px, texte 200 %', (
        tester,
      ) async {
        await pump(tester, const DepositScreen(), size: size, textScale: 2);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('révision IRL 178', () {
    testWidgets('désactivée : réglages estompés et état vide', (tester) async {
      await pump(tester, const IrlScreen());
      expect(find.text('Activer la révision IRL'), findsOneWidget);
      expect(find.text('Aucune révision à afficher'), findsOneWidget);
      expect(find.text('AAAA-T1'), findsNothing);
    });

    testWidgets('sauvegarde sans validation quand elle est désactivée', (
      tester,
    ) async {
      final app = await pump(tester, const IrlScreen());
      await save(tester);
      expect(app.put('irl').body, {
        'enabled': false,
        'reference_quarter': 1,
        'reference_year': null,
        'index_hundredths': null,
        'notify_revisions': true,
      });
    });

    testWidgets('active et sauvegarde l\'indice', (tester) async {
      final app = await pump(tester, const IrlScreen());
      await tester.tap(find.byType(AgSwitch).first);
      await tester.pumpAndSettle();
      await tapText(tester, 'T1 - 1er trimestre');
      await tester.tap(find.text('T3 - 3e trimestre'));
      await tester.pumpAndSettle();
      await typeIn(tester, 'Année de référence', '2026');
      await typeIn(tester, 'Valeur de l’indice IRL', '145,27');
      expect(find.textContaining('2026-T3'), findsOneWidget);
      await tester.tap(find.byType(AgSwitch).last);
      await tester.pumpAndSettle();
      await save(tester);
      expect(app.put('irl').body, {
        'enabled': true,
        'reference_quarter': 3,
        'reference_year': 2026,
        'index_hundredths': 14527,
        'notify_revisions': false,
      });
      expect(find.text('Paramètres IRL sauvegardés'), findsOneWidget);
    });

    testWidgets('activée : année et indice invalides refusés', (tester) async {
      final app = await pump(tester, const IrlScreen());
      await tester.tap(find.byType(AgSwitch).first);
      await tester.pumpAndSettle();
      await typeIn(tester, 'Année de référence', '26');
      await typeIn(tester, 'Valeur de l’indice IRL', 'abc');
      await save(tester);
      expect(app.writes(), isEmpty);
      expect(find.text('Année à 4 chiffres (ex : 2026).'), findsOneWidget);
      expect(find.text('Indice invalide (ex : 145,27).'), findsOneWidget);
      expect(find.text('2 champs à corriger.'), findsOneWidget);
    });

    testWidgets('relit les valeurs enregistrées', (tester) async {
      await pump(
        tester,
        const IrlScreen(),
        backend: SettingsBackend(list: 'settings/list_customized'),
      );
      expect(find.text('T3 - 3e trimestre'), findsOneWidget);
      expect(find.textContaining('2026-T3'), findsOneWidget);
    });

    testWidgets('rôle sans droit d\'écriture : lecture seule', (tester) async {
      final app = await pump(
        tester,
        const IrlScreen(),
        backend: SettingsBackend(roles: 'organization/roles_manager'),
      );
      await tester.tap(find.text('Sauvegarder'));
      await tester.pumpAndSettle();
      expect(app.writes(), isEmpty);
    });

    for (final size in [const Size(375, 812), const Size(320, 640)]) {
      testWidgets('sans débordement à ${size.width.toInt()} px, texte 200 %', (
        tester,
      ) async {
        await pump(
          tester,
          const IrlScreen(),
          backend: SettingsBackend(list: 'settings/list_customized'),
          size: size,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}

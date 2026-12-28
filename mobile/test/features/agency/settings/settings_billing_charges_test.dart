import 'package:eguardimmo/features/agency/org_ui/ag_fields.dart';
import 'package:eguardimmo/features/agency/settings/screens/billing_screen.dart';
import 'package:eguardimmo/features/agency/settings/screens/charges_screen.dart';
import 'package:eguardimmo/features/agency/settings/widgets/settings_choice.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'settings_harness.dart';

Finder choiceField(String label) =>
    find.byWidgetPredicate((w) => w is SettingsChoiceField && w.label == label);

Future<void> pick(WidgetTester tester, String label, String option) async {
  await scrollTo(tester, choiceField(label));
  await tester.tap(choiceField(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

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

  Future<void> toggle(WidgetTester tester, int index) async {
    final finder = find.byType(AgSwitch).at(index);
    await scrollTo(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('quittances et baux 175', () {
    testWidgets('affiche les références, délais et taux par défaut', (
      tester,
    ) async {
      await pump(tester, const BillingScreen());
      expect(find.text('Quittances & baux'), findsWidgets);
      expect(find.text('QT-AAAA-NNNN'), findsOneWidget);
      expect(find.text('AV-AAAA-NNNN'), findsOneWidget);
      expect(find.text('FA-AAAA-NNNN'), findsOneWidget);
      expect(find.text('AF-AAAA-NNNN'), findsOneWidget);
      expect(
        find.text('Aperçu de la prochaine quittance : QT-2026-NNNN'),
        findsOneWidget,
      );
      expect(find.text('5 j'), findsOneWidget);
      expect(find.text('3 j'), findsOneWidget);
      await scrollTo(tester, find.text('30 j'));
      expect(find.text('30 j'), findsOneWidget);
    });

    testWidgets('sauvegarde les délais, le taux et l\'envoi automatique', (
      tester,
    ) async {
      final app = await pump(tester, const BillingScreen());
      await tapLabel(tester, 'Augmenter : Jours pour payer');
      await tapLabel(tester, 'Augmenter : Jours pour payer');
      await tapLabel(tester, 'Diminuer : Jours de grâce');
      await pick(tester, 'Taux de retard', '8 %');
      await toggle(tester, 1);
      await save(tester);
      expect(app.put('billing').body, {
        'payment_days': 7,
        'grace_days': 2,
        'late_rate_basis_points': 800,
        'auto_send_receipts': true,
      });
      expect(app.puts('$base/legal-identity'), isEmpty);
      expect(find.text('Paramètres quittances sauvegardés'), findsOneWidget);
    });

    testWidgets('envoie le régime de TVA et le délai de règlement', (
      tester,
    ) async {
      final app = await pump(tester, const BillingScreen());
      await tapText(tester, 'Franchise en base');
      await toggle(tester, 0);
      await tapLabel(tester, 'Augmenter : Délai de règlement');
      await save(tester);
      final identity = app.puts('$base/legal-identity').single.json;
      expect(identity['vat_regime'], 'franchise');
      expect(identity['vat_on_debits'], true);
      expect(identity['payment_terms_days'], 35);
      expect(identity['legal_name'], 'Cabinet Delmas');
      expect(app.puts('$settingsPath/billing'), hasLength(1));
    });

    testWidgets('les compteurs restent dans leurs bornes', (tester) async {
      await pump(tester, const BillingScreen());
      for (var i = 0; i < 5; i++) {
        await tapLabel(tester, 'Diminuer : Jours de grâce');
      }
      expect(find.text('0 j'), findsOneWidget);
      await scrollTo(
        tester,
        find.bySemanticsLabel('Augmenter : Jours pour payer'),
      );
      for (var i = 0; i < 100; i++) {
        await tester.tap(
          find.bySemanticsLabel('Augmenter : Jours pour payer'),
          warnIfMissed: false,
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('90 j'), findsOneWidget);
    });

    testWidgets('sans identité légale, le régime de TVA est bloqué', (
      tester,
    ) async {
      final app = await pump(
        tester,
        const BillingScreen(),
        backend: SettingsBackend(legal: null),
      );
      await scrollTo(
        tester,
        find.textContaining('Renseignez d’abord l’identité légale'),
      );
      expect(
        find.textContaining('Renseignez d’abord l’identité légale'),
        findsOneWidget,
      );
      await pick(tester, 'Taux de retard', '10 %');
      await save(tester);
      expect(app.put('billing').json['late_rate_basis_points'], 1000);
      expect(app.puts('$base/legal-identity'), isEmpty);
    });

    testWidgets('rôle sans droit d\'écriture : lecture seule', (tester) async {
      final app = await pump(
        tester,
        const BillingScreen(),
        backend: SettingsBackend(roles: 'organization/roles_manager'),
      );
      expect(
        find.text(
          'Seuls les titulaires et les administrateurs peuvent modifier ces paramètres.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Sauvegarder'));
      await tester.pumpAndSettle();
      expect(app.writes(), isEmpty);
    });

    for (final size in [const Size(375, 812), const Size(320, 640)]) {
      testWidgets('sans débordement à ${size.width.toInt()} px, texte 200 %', (
        tester,
      ) async {
        await pump(tester, const BillingScreen(), size: size, textScale: 2);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('charges 176', () {
    testWidgets('affiche les valeurs par défaut', (tester) async {
      await pump(tester, const ChargesScreen());
      expect(find.text('Forfaitaire'), findsOneWidget);
      expect(find.text('Estimé'), findsOneWidget);
      await scrollTo(tester, choiceField('Clé de répartition par défaut'));
      expect(find.text('Tantièmes'), findsOneWidget);
      expect(find.text('Sur les prochains loyers'), findsOneWidget);
      expect(find.text('Mars (3)'), findsNothing);
    });

    testWidgets('sauvegarde la régularisation personnalisée', (tester) async {
      final app = await pump(tester, const ChargesScreen());
      await tapText(tester, 'Estimé');
      await toggle(tester, 0);
      expect(find.text('Mars (3)'), findsOneWidget);
      await tapText(tester, 'Mars (3)');
      await tester.tap(find.text('Juin (6)'));
      await tester.pumpAndSettle();
      await pick(tester, 'Clé de répartition par défaut', 'Surface');
      await tapText(tester, 'Étalé sur 12 mois');
      await save(tester);
      expect(app.put('charges').body, {
        'provision_mode': 'estimated',
        'regularization_enabled': true,
        'regularization_month': 6,
        'allocation_key': 'surface',
        'settlement': 'spread_12',
      });
      expect(find.text('Paramètres charges sauvegardés'), findsOneWidget);
    });

    testWidgets('la clé et le règlement sont inertes sans régularisation', (
      tester,
    ) async {
      final app = await pump(tester, const ChargesScreen());
      await scrollTo(tester, choiceField('Clé de répartition par défaut'));
      await tester.tap(
        choiceField('Clé de répartition par défaut'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Surface'), findsNothing);
      await save(tester);
      expect(app.put('charges').json['allocation_key'], 'tantiemes');
    });

    for (final size in [const Size(375, 812), const Size(320, 640)]) {
      testWidgets('sans débordement à ${size.width.toInt()} px, texte 200 %', (
        tester,
      ) async {
        await pump(
          tester,
          const ChargesScreen(),
          backend: SettingsBackend(list: 'settings/list_customized'),
          size: size,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Juin (6)'), findsOneWidget);
      });
    }
  });
}

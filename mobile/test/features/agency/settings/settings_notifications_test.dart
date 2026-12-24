import 'package:eguardimmo/features/agency/org_ui/ag_fields.dart';
import 'package:eguardimmo/features/agency/settings/screens/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'settings_harness.dart';

void main() {
  Future<SettingsApp> pump(
    WidgetTester tester, {
    SettingsBackend? backend,
    double textScale = 1,
    Size size = const Size(390, 844),
  }) => pumpSettings(
    tester,
    screen: const NotificationsScreen(),
    backend: backend,
    textScale: textScale,
    size: size,
  );

  group('notifications 179', () {
    testWidgets('affiche délais, canaux et événements', (tester) async {
      await pump(tester);
      expect(find.text('Notifications par e-mail'), findsOneWidget);
      expect(find.text('Notifications mobiles'), findsOneWidget);
      expect(find.text('Notifications dans l’application'), findsOneWidget);
      expect(find.text('Loyer en retard'), findsOneWidget);
      expect(find.byType(AgSwitch), findsNWidgets(9));
    });

    testWidgets('sauvegarde les délais, canaux et événements', (tester) async {
      final app = await pump(tester);
      await typeIn(tester, 'Jours avant échéance loyer', '7');
      await typeIn(tester, 'Jours après impayé', '2');
      for (final index in [1, 2, 4, 8]) {
        final finder = find.byType(AgSwitch).at(index);
        await scrollTo(tester, finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }
      await save(tester);
      expect(app.put('notifications').body, {
        'due_days_before': 7,
        'late_days_after': 2,
        'channels': {'email': true, 'push': true, 'in_app': false},
        'events': {
          'late_rent': true,
          'payment_recorded': false,
          'charges_regularization_due': true,
          'lease_signed': true,
          'certificate_renewal': false,
          'intervention_request': false,
        },
      });
      expect(find.text('Paramètres notifications sauvegardés'), findsOneWidget);
    });

    testWidgets('refuse un délai vide ou à trois chiffres', (tester) async {
      final app = await pump(tester);
      await typeIn(tester, 'Jours avant échéance loyer', '');
      await typeIn(tester, 'Jours après impayé', '100');
      await save(tester);
      expect(app.writes(), isEmpty);
      expect(find.text('Champ requis'), findsOneWidget);
      await scrollTo(tester, find.text('1 champ à corriger.'));
      expect(find.text('1 champ à corriger.'), findsOneWidget);
    });

    testWidgets('rôle sans droit d\'écriture : lecture seule', (tester) async {
      final app = await pump(
        tester,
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
        await pump(tester, size: size, textScale: 2);
        expect(tester.takeException(), isNull);
      });
    }
  });
}

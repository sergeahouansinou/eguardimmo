import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/settings/screens/settings_hub_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'settings_harness.dart';

void main() {
  Future<SettingsApp> pumpHub(
    WidgetTester tester, {
    SettingsBackend? backend,
    double textScale = 1,
    Size size = const Size(390, 844),
  }) => pumpSettings(
    tester,
    screen: const SettingsHubScreen(),
    withOffer: true,
    backend: backend,
    textScale: textScale,
    size: size,
  );

  group('hub 173', () {
    testWidgets('affiche les six sections avec leur état par défaut', (
      tester,
    ) async {
      await pumpHub(tester);
      expect(find.text('Paramètres agence'), findsWidgets);
      for (final title in [
        'Général',
        'Quittances & Baux',
        'Révision IRL',
        'Charges',
        'Dépôt de garantie',
        'Notifications',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(find.text('FR · SAS'), findsOneWidget);
      expect(find.text('5 j · retard 5,0 %'), findsOneWidget);
      expect(find.text('Désactivée'), findsOneWidget);
      expect(
        find.text('Forfaitaire · régularisation désactivée'),
        findsOneWidget,
      );
      expect(find.text('1 mois · retour 30 j / 60 j'), findsOneWidget);
      expect(find.text('3 j avant · e-mail'), findsOneWidget);
    });

    testWidgets('résume les paramètres personnalisés', (tester) async {
      await pumpHub(
        tester,
        backend: SettingsBackend(list: 'settings/list_customized'),
      );
      expect(find.text('10 j · retard 8,0 %'), findsOneWidget);
      expect(find.text('T3 2026 · indice 145,27'), findsOneWidget);
      expect(find.text('Estimé · régularisation en juin'), findsOneWidget);
      expect(find.text('2 mois · retour 30 j / 60 j'), findsOneWidget);
      expect(find.text('7 j avant · e-mail · mobile'), findsOneWidget);
    });

    testWidgets('affiche le propriétaire et l\'essai en cours', (tester) async {
      await pumpHub(tester);
      expect(find.text('Propriétaire : Awa Diallo'), findsOneWidget);
      expect(find.text('Essai complet · 6 jours restants'), findsOneWidget);
      expect(find.text('Essai'), findsOneWidget);
    });

    testWidgets('abonnement absent et propriétaire indisponible', (
      tester,
    ) async {
      await pumpHub(
        tester,
        backend: SettingsBackend(
          subscription: null,
          onCall: (call) => call.path.endsWith('/members')
              ? apiProblem('organization/problem_role_forbidden', status: 500)
              : null,
        ),
      );
      expect(find.text('Aucun abonnement'), findsOneWidget);
      expect(
        find.text('Propriétaire indisponible pour le moment'),
        findsOneWidget,
      );
      expect(find.text('Essai'), findsNothing);
    });

    testWidgets('ouvre chaque section', (tester) async {
      final routes = {
        'Général': RouteName.agencySettingsGeneral,
        'Quittances & Baux': RouteName.agencySettingsBilling,
        'Révision IRL': RouteName.agencySettingsIrl,
        'Charges': RouteName.agencySettingsCharges,
        'Dépôt de garantie': RouteName.agencySettingsDeposit,
        'Notifications': RouteName.agencySettingsNotifications,
        'Transférer la propriété': RouteName.agencyTransfer,
        'Abonnement': RouteName.agencySubscription,
      };
      for (final entry in routes.entries) {
        await tester.pumpWidget(const SizedBox());
        await pumpHub(tester);
        await tapText(tester, entry.key);
        expect(find.text('Route : ${entry.value}'), findsOneWidget);
      }
    });

    testWidgets('réinitialise après confirmation', (tester) async {
      final app = await pumpHub(
        tester,
        backend: SettingsBackend(list: 'settings/list_customized'),
      );
      await tapText(tester, 'Réinitialiser les paramètres');
      expect(
        find.text(
          'Cette action restaurera tous les paramètres aux valeurs par défaut. Continuer ?',
        ),
        findsOneWidget,
      );
      expect(app.writes(), isEmpty);
      await tester.tap(find.text('Réinitialiser').last);
      await tester.pumpAndSettle();
      expect(
        [for (final call in app.writes()) '${call.method} ${call.path}'],
        ['DELETE $settingsPath'],
      );
      expect(find.text('Paramètres réinitialisés'), findsOneWidget);
    });

    testWidgets('annuler la confirmation n\'écrit rien', (tester) async {
      final app = await pumpHub(tester);
      await tapText(tester, 'Réinitialiser les paramètres');
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(app.writes(), isEmpty);
    });

    testWidgets('un gestionnaire ne peut pas réinitialiser', (tester) async {
      final app = await pumpHub(
        tester,
        backend: SettingsBackend(roles: 'organization/roles_manager'),
      );
      await tester.tap(find.text('Réinitialiser les paramètres'));
      await tester.pumpAndSettle();
      expect(find.text('Annuler'), findsNothing);
      expect(app.writes(), isEmpty);
    });

    testWidgets('échec du chargement puis reprise', (tester) async {
      var fail = true;
      await pumpHub(
        tester,
        backend: SettingsBackend(
          onCall: (call) => fail && call.path == settingsPath
              ? apiProblem('settings/problem_role_forbidden', status: 403)
              : null,
        ),
      );
      expect(find.text('Réessayer'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Général'), findsOneWidget);
    });

    for (final size in [const Size(375, 812), const Size(320, 640)]) {
      testWidgets('sans débordement à ${size.width.toInt()} px, texte 200 %', (
        tester,
      ) async {
        await pumpHub(tester, size: size, textScale: 2);
        expect(tester.takeException(), isNull);
        expect(find.text('Général'), findsOneWidget);
      });
    }
  });
}

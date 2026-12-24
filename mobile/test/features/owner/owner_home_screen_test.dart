import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import 'owner_finance_api.dart';
import 'owner_property_api.dart';

String _xof(int minor) => Formatters.money(minor, currency: 'XOF');

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = ownerFinanceApi,
  Size size = const Size(390, 4000),
  double textScale = 1,
}) => openOwner(
  tester,
  RouteName.ownerHome,
  handler: handler,
  size: size,
  textScale: textScale,
);

FakeHandler _homeWith(void Function(Map<String, Object?> data) change) =>
    (call) {
      if (call.method == 'GET' && call.path == '/owner/home') {
        final body = apiObject('owner/home');
        change(body['data']! as Map<String, Object?>);
        return body;
      }
      return ownerFinanceApi(call);
    };

void main() {
  group('198 · tableau de bord', () {
    testWidgets('mois, chiffres, virement et alertes du serveur', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Tableau de bord'), findsOneWidget);
      expect(find.text('Novembre 2026'), findsOneWidget);
      expect(find.text(_xof(700000)), findsWidgets);
      expect(find.text('sur ${_xof(1200000)} appelés'), findsOneWidget);
      expect(find.text('À verser'), findsOneWidget);
      expect(find.text(_xof(641200)), findsWidgets);
      expect(find.text('Honoraires du mois'), findsOneWidget);
      expect(find.text(_xof(58800)), findsOneWidget);
      expect(find.text('Taux d’encaissement'), findsOneWidget);
      expect(find.text('Prochain virement'), findsOneWidget);
      expect(
        find.text(
          'Le jour de reversement de votre mandat n’est pas encore arrivé.',
        ),
        findsOneWidget,
      );
      expect(find.text('Alertes'), findsOneWidget);
      expect(find.text('Impayé'), findsOneWidget);
      expect(find.text('Nouveau'), findsOneWidget);
      expect(find.text('À suivre'), findsOneWidget);
      expect(find.text('Loyers encaissés par mois'), findsOneWidget);
      for (final month in ['Juin', 'Juil.', 'Août', 'Sep.', 'Oct.', 'Nov.']) {
        expect(find.text(month), findsOneWidget);
      }
      expect(find.text('Mon mandat'), findsOneWidget);
      expect(find.text('7,00 % HT'), findsOneWidget);
      expect(find.text('le 5 de chaque mois'), findsOneWidget);
      expect(find.textContaining('bientôt', findRichText: true), findsNothing);
    });

    testWidgets('six mois de loyers demandés pour l’agence sélectionnée', (
      tester,
    ) async {
      final app = await _open(tester);
      final months = [
        for (final call in app.api.calls)
          if (call.path.startsWith('/owner/rent/')) call.path.substring(12),
      ];
      expect(months, [
        '2026-06',
        '2026-07',
        '2026-08',
        '2026-09',
        '2026-10',
        '2026-11',
      ]);
    });

    testWidgets('aucun bien ni alerte : sections vides masquées', (
      tester,
    ) async {
      await _open(
        tester,
        handler: _homeWith((data) {
          data['units'] = <Object?>[];
          data['last_report'] = null;
          data['payouts'] = null;
          data['counters'] = {
            'units_total': 0,
            'units_occupied': 0,
            'units_vacant': 0,
            'quotes_to_decide': 0,
          };
          (data['month']! as Map<String, Object?>)['arrears'] = {
            'amount': {'amount': 0, 'currency': 'XOF'},
            'count': 0,
            'max_days_late': 0,
          };
        }),
      );
      expect(find.text('Novembre 2026'), findsOneWidget);
      expect(find.text('Alertes'), findsNothing);
      expect(find.text('Prochain virement'), findsNothing);
      expect(find.text('Total biens'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('échec du chargement : message puis « Réessayer »', (
      tester,
    ) async {
      var fail = true;
      await _open(
        tester,
        handler: failing(
          ownerFinanceApi,
          (call) => call.path == '/owner/home',
          failure: () => fail,
        ),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      expect(find.text('Novembre 2026'), findsNothing);
      fail = false;
      await tapText(tester, 'Réessayer');
      expect(find.text('Novembre 2026'), findsOneWidget);
    });

    testWidgets('« Relevés » ouvre les relevés', (tester) async {
      final app = await _open(tester);
      await tapText(tester, 'Relevés');
      expect(app.router.current, const AppLocation(RouteName.ownerStatement));
    });

    testWidgets('activité « Virements » ouvre les virements', (tester) async {
      final app = await _open(tester);
      await tapText(tester, 'Virements');
      expect(app.router.current, const AppLocation(RouteName.ownerPayouts));
    });

    testWidgets('activité « Fiscalité » ouvre la fiscalité', (tester) async {
      final app = await _open(tester);
      await tapText(tester, 'Fiscalité');
      expect(app.router.current, const AppLocation(RouteName.ownerTax));
    });

    testWidgets('alerte « Nouveau relevé » ouvre ce relevé', (tester) async {
      final app = await _open(tester);
      await tapText(tester, 'Nouveau relevé : octobre 2026');
      expect(
        app.router.current,
        const AppLocation(
          RouteName.ownerStatementDetail,
          ResourceArgs('0193a5e1-0000-7000-8000-0000000000e1'),
        ),
      );
    });

    testWidgets('loyer en retard : ouvre le bien concerné', (tester) async {
      final app = await _open(tester);
      await tapText(tester, '1 loyer en retard · ${_xof(500000)}');
      expect(
        app.router.current,
        const AppLocation(RouteName.ownerProperty, ResourceArgs(unitB2)),
      );
    });

    testWidgets('« Tout voir » ouvre les biens', (tester) async {
      final app = await _open(tester);
      await tapText(tester, 'Tout voir');
      expect(app.router.current, const AppLocation(RouteName.ownerProperties));
    });

    testWidgets('320 px et texte ×1,6 : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 640), textScale: 1.6);
      expect(find.text('Novembre 2026'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

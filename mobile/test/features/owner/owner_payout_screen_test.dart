import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import 'owner_finance_api.dart';

String _xof(int minor) => Formatters.money(minor, currency: 'XOF');

Future<Harness> _open(
  WidgetTester tester, {
  String number = 'RV-2026-0006',
  FakeHandler handler = ownerFinanceApi,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) async {
  final app = await openOwner(
    tester,
    RouteName.ownerPayouts,
    handler: handler,
    size: size,
    textScale: textScale,
  );
  await tapTooltip(tester, 'Voir le virement $number');
  return app;
}

void main() {
  group('204 · fiche d’un virement', () {
    testWidgets('virement versé : en-tête, suivi et détail', (tester) async {
      await _open(tester);
      expect(find.text('Virement'), findsOneWidget);
      expect(find.text('Versé'), findsWidgets);
      expect(find.text('RV-2026-0006'), findsWidgets);
      expect(find.text(_xof(600000)), findsWidgets);
      expect(find.text('Reversement d’octobre 2026'), findsOneWidget);
      expect(find.text('Versé le 5 oct. 2026 · Agence du Lac'), findsOneWidget);
      expect(find.text('Suivi'), findsOneWidget);
      expect(find.text('Reversement calculé'), findsOneWidget);
      expect(find.text('Virement ordonné par l’agence'), findsOneWidget);
      expect(find.text('Versé sur le compte •••• 1234'), findsOneWidget);
      expect(find.text('Détail'), findsOneWidget);
      expect(find.text('Référence'), findsOneWidget);
      expect(find.text('Montant net'), findsOneWidget);
      expect(find.text('Date d’exécution'), findsOneWidget);
      expect(find.text('5 oct. 2026'), findsWidgets);
      expect(find.text('Compte bénéficiaire'), findsOneWidget);
      expect(find.text('•••• 1234'), findsOneWidget);
      expect(find.text('Bénéficiaire'), findsOneWidget);
      expect(find.text('Famille Dossou'), findsOneWidget);
    });

    testWidgets('virement en cours : étape à venir et date prévue', (
      tester,
    ) async {
      await _open(tester, number: 'RV-2026-0007');
      expect(find.text('En cours'), findsWidgets);
      expect(find.text('Reversement de décembre 2026'), findsOneWidget);
      expect(find.text('Versement sur le compte •••• 1234'), findsOneWidget);
      expect(find.text('Prévu le 5 déc. 2026'), findsWidgets);
      expect(find.text('Date prévue'), findsOneWidget);
      expect(find.text('Date d’exécution'), findsNothing);
    });

    testWidgets('virement retourné : étape en échec, sans compte', (
      tester,
    ) async {
      await _open(tester, number: 'RV-2026-0005');
      expect(find.text('Retourné'), findsWidgets);
      expect(find.text('Retourné par la banque'), findsOneWidget);
      expect(find.text('Exécuté le 5 sept. 2026'), findsWidgets);
      expect(find.text('Compte bénéficiaire'), findsNothing);
    });

    testWidgets('virement absent de la liste : message dédié', (tester) async {
      var vanished = false;
      await openOwner(
        tester,
        RouteName.ownerPayouts,
        size: const Size(390, 2400),
        handler: (call) =>
            vanished && call.method == 'GET' && call.path == '/owner/payouts'
            ? {
                'data': <Object?>[],
                'meta': {'next_cursor': null},
                'upcoming': <Object?>[],
              }
            : ownerFinanceApi(call),
      );
      vanished = true;
      await tapTooltip(tester, 'Voir le virement RV-2026-0006');
      expect(find.text('Ce virement est introuvable.'), findsOneWidget);
      expect(find.text('Suivi'), findsNothing);
    });

    testWidgets('échec du chargement : message puis « Réessayer »', (
      tester,
    ) async {
      var fail = false;
      await openOwner(
        tester,
        RouteName.ownerPayouts,
        size: const Size(390, 2400),
        handler: failing(
          ownerFinanceApi,
          (call) => call.path == '/owner/payouts',
          failure: () => fail,
        ),
      );
      fail = true;
      await tapTooltip(tester, 'Voir le virement RV-2026-0006');
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Réessayer');
      expect(find.text('Suivi'), findsOneWidget);
    });

    testWidgets('l’IBAN complet n’apparaît jamais à l’écran', (tester) async {
      await _open(tester);
      final texts = find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data ?? '')
          .join(' ');
      expect(RegExp(r'[A-Z]{2}\d{2}[A-Z0-9]{10,}').hasMatch(texts), isFalse);
    });

    testWidgets('320 px et texte ×1,6 : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(find.text('Suivi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320 px et texte ×1,6 : virement retourné sans débordement', (
      tester,
    ) async {
      await _open(
        tester,
        number: 'RV-2026-0005',
        size: const Size(320, 2400),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

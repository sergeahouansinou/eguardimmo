import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import 'pay_rent_helpers.dart';

const _noticePath = '/tenant/rent/installments/$payDecember/notice/download';
String _eur(int minor) => Formatters.money(minor, currency: 'EUR');
final _pdf = Uint8List.fromList('%PDF-1.7 avis'.codeUnits);

Object? _api(RecordedCall call) =>
    call.method == 'DOWNLOAD' && call.path == _noticePath ? _pdf : payApi(call);

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = _api,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: handler,
  location: RouteName.tenantRent,
  size: size,
  textScale: textScale,
);

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('190 · mes quittances', () {
    testWidgets('reste à payer et échéance du serveur', (tester) async {
      await _open(tester);
      expect(find.text('Mes quittances'), findsOneWidget);
      expect(find.text('Reste à payer'), findsOneWidget);
      expect(find.text(_eur(35000)), findsWidgets);
      expect(find.text('1 échéance ouverte'), findsOneWidget);
      expect(find.text('Décembre 2026'), findsOneWidget);
      expect(find.text('Partielle · En retard'), findsOneWidget);
      expect(find.text('Payé ${_eur(30000)}'), findsOneWidget);
      expect(find.text('Reste ${_eur(35000)}'), findsOneWidget);
    });

    testWidgets('« Payer en ligne » ouvre le paiement du bail', (tester) async {
      final app = await _open(tester);
      await _tap(tester, 'Payer en ligne');
      expect(
        app.router.current,
        const AppLocation(RouteName.tenantPayRent, ResourceArgs(payLease)),
      );
    });

    testWidgets('toucher une échéance ouvre sa quittance', (tester) async {
      final app = await _open(tester);
      await _tap(tester, 'Décembre 2026');
      expect(
        app.router.current,
        const AppLocation(
          RouteName.tenantInstallment,
          ResourceArgs(payDecember),
        ),
      );
    });

    testWidgets('échec du chargement : message puis reprise', (tester) async {
      var fail = true;
      await _open(
        tester,
        handler: (call) => call.path == '/tenant/rent/installments' && fail
            ? networkFailure()
            : _api(call),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await _tap(tester, 'Réessayer');
      expect(find.text('Décembre 2026'), findsOneWidget);
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(tester.takeException(), isNull);
    });
  });

  group('191 · détail d’une quittance', () {
    Future<Harness> openDetail(
      WidgetTester tester, {
      FakeHandler handler = _api,
      Size size = const Size(390, 2400),
      double textScale = 1,
    }) async {
      final app = await _open(
        tester,
        handler: handler,
        size: size,
        textScale: textScale,
      );
      await _tap(tester, 'Décembre 2026');
      return app;
    }

    testWidgets('numéro, informations et montants du serveur', (tester) async {
      await openDetail(tester);
      expect(find.text('Quittance'), findsOneWidget);
      expect(
        find.text('N° AV-2026-0001 · émise le 6 déc. 2026'),
        findsOneWidget,
      );
      expect(find.text('Informations'), findsOneWidget);
      expect(find.text('Reste dû'), findsOneWidget);
      expect(find.text(_eur(35000)), findsWidgets);
      expect(find.text('Avis émis le'), findsOneWidget);
      expect(find.text('Paiements'), findsOneWidget);
    });

    testWidgets('avis PDF : téléchargé puis remis à la feuille de partage', (
      tester,
    ) async {
      final app = await openDetail(tester);
      await _tap(tester, 'Télécharger');
      final shared = app.sharer.shared.single;
      expect(shared.fileName, 'Avis-AV-2026-0001.pdf');
      expect(shared.mimeType, 'application/pdf');
      expect(shared.bytes, _pdf);
      expect(
        app.api.calls.where(
          (c) => c.method == 'DOWNLOAD' && c.path == _noticePath,
        ),
        isNotEmpty,
      );
    });

    testWidgets('avis PDF : échec affiché, rien n’est partagé', (tester) async {
      final app = await openDetail(
        tester,
        handler: (call) =>
            call.method == 'DOWNLOAD' ? networkFailure() : _api(call),
      );
      await _tap(tester, 'Télécharger');
      expect(find.textContaining('Connexion impossible'), findsWidgets);
      expect(app.sharer.shared, isEmpty);
    });

    testWidgets('« Paiements » ouvre les paiements de l’échéance', (
      tester,
    ) async {
      final app = await openDetail(tester);
      await _tap(tester, 'Paiements');
      expect(
        app.router.current,
        const AppLocation(RouteName.tenantPayments, ResourceArgs(payDecember)),
      );
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await openDetail(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(tester.takeException(), isNull);
    });
  });

  group('192 · paiements reçus', () {
    Future<Harness> openPayments(
      WidgetTester tester, {
      FakeHandler handler = _api,
      Size size = const Size(390, 2400),
      double textScale = 1,
    }) async {
      final app = await _open(
        tester,
        handler: handler,
        size: size,
        textScale: textScale,
      );
      await _tap(tester, 'Décembre 2026');
      await _tap(tester, 'Paiements');
      return app;
    }

    testWidgets('échéance partielle : payé, reste et paiement imputé', (
      tester,
    ) async {
      await openPayments(tester);
      expect(find.text('Paiements reçus'), findsOneWidget);
      expect(find.text('1 enregistré'), findsOneWidget);
      expect(find.text('Payé'), findsOneWidget);
      expect(find.text(_eur(30000)), findsWidgets);
      expect(find.text('Reste'), findsOneWidget);
      expect(find.text('Payer le reste · ${_eur(35000)}'), findsOneWidget);
      expect(find.text('Paiement du loyer'), findsOneWidget);
      expect(find.text('Virement'), findsOneWidget);
      expect(find.text('Enregistré'), findsOneWidget);
    });

    testWidgets('« Payer le reste » ouvre le paiement du bail', (tester) async {
      final app = await openPayments(tester);
      await _tap(tester, 'Payer le reste · ${_eur(35000)}');
      expect(
        app.router.current,
        const AppLocation(RouteName.tenantPayRent, ResourceArgs(payLease)),
      );
    });

    testWidgets('filtre « Annulés » : aucun paiement trouvé', (tester) async {
      await openPayments(tester);
      await _tap(tester, 'Tous');
      await _tap(tester, 'Annulés');
      expect(find.text('Aucun paiement trouvé'), findsOneWidget);
      expect(find.text('Paiement du loyer'), findsNothing);
    });

    testWidgets('échec du chargement des paiements : message puis reprise', (
      tester,
    ) async {
      var fail = false;
      await openPayments(
        tester,
        handler: (call) => call.path == '/tenant/rent/payments' && fail
            ? networkFailure()
            : _api(call),
      );
      expect(find.text('Paiement du loyer'), findsOneWidget);
      fail = true;
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await openPayments(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(tester.takeException(), isNull);
    });
  });
}

import 'package:eguardimmo/core/services/payment_sheet.dart';
import 'package:eguardimmo/features/tenant/viewmodels/pay_rent_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import 'pay_rent_helpers.dart';

Object? _sheetApi(
  RecordedCall call, {
  String status = 'tenant/online_payment_sheet',
}) => switch ((call.method, call.path)) {
  ('POST', '/tenant/online-payments') => apiFixture(
    'tenant/online_payment_sheet',
  ),
  ('GET', '/tenant/online-payments/$payPayment') => apiFixture(status),
  _ => payApi(call),
};

Future<void> _payNow(WidgetTester tester) async {
  await tapText(tester, 'Continuer');
  await tapText(tester, 'Payer $payRest');
}

void main() {
  testWidgets('fenêtre : ouverte dès la création, aucune page externe', (
    tester,
  ) async {
    final sheet = FakePaymentSheet(outcome: const PaymentSheetCanceled());
    final app = await openPayment(
      tester,
      handler: _sheetApi,
      paymentSheet: sheet,
    );
    expect(
      find.text(
        'Vous serez redirigé vers la page sécurisée du prestataire. Une quittance vous est envoyée une fois le loyer soldé.',
      ),
      findsNothing,
    );
    await tapText(tester, 'Continuer');
    expect(
      find.text(
        'Vous serez redirigé vers la page sécurisée du prestataire. Une quittance vous est envoyée une fois le loyer soldé.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'Payer $payRest');

    expect(sheet.presented.single.account, 'acct_1TfakeConnect01');
    expect(app.opener.opened, isEmpty);
    expect(find.text('En attente de paiement'), findsNWidgets(2));
    expect(find.text('Annuler'), findsOneWidget);
    expect(find.text('Reprendre'), findsOneWidget);
    expect(find.text('Ouvrir la page de paiement'), findsNothing);

    await tapText(tester, 'Reprendre');
    expect(sheet.presented, hasLength(2));
  });

  testWidgets('fenêtre : paiement validé, attente du prestataire sans bouton', (
    tester,
  ) async {
    final sheet = FakePaymentSheet();
    await openPayment(tester, handler: _sheetApi, paymentSheet: sheet);
    await _payNow(tester);

    expect(sheet.presented, hasLength(1));
    expect(find.text('En attente de paiement'), findsNWidgets(2));
    expect(find.text('Reprendre'), findsNothing);
    expect(find.text('Annuler'), findsNothing);
  });

  testWidgets('fenêtre : succès confirmé, retour aux loyers proposé', (
    tester,
  ) async {
    await openPayment(
      tester,
      handler: (call) =>
          _sheetApi(call, status: 'tenant/online_payment_sheet_succeeded'),
    );
    await _payNow(tester);

    expect(find.text('Paiement confirmé'), findsNWidgets(2));
    expect(find.text('Voir mes quittances'), findsOneWidget);
    expect(find.text('Reprendre'), findsNothing);
  });

  testWidgets('fenêtre : échec affiché, reprise possible', (tester) async {
    final sheet = FakePaymentSheet(outcome: const PaymentSheetFailed());
    await openPayment(tester, handler: _sheetApi, paymentSheet: sheet);
    await _payNow(tester);

    expect(find.text(PayRentViewModel.sheetUnavailable), findsOneWidget);
    expect(find.text('Paiement confirmé'), findsNothing);
    sheet.outcome = const PaymentSheetCanceled();
    await tapText(tester, 'Reprendre');
    expect(sheet.presented, hasLength(2));
    expect(find.text(PayRentViewModel.sheetUnavailable), findsNothing);
  });

  testWidgets('fenêtre : éléments absents, rien n’est ouvert', (tester) async {
    final sheet = FakePaymentSheet();
    final app = await openPayment(
      tester,
      paymentSheet: sheet,
      handler: (call) =>
          call.method == 'POST' && call.path == '/tenant/online-payments'
          ? (() {
              final body =
                  apiFixture('tenant/online_payment_sheet')!
                      as Map<String, Object?>;
              final data = {...body['data']! as Map<String, Object?>};
              data['client_secret'] = null;
              return {'data': data};
            })()
          : _sheetApi(call),
    );
    await _payNow(tester);

    expect(sheet.presented, isEmpty);
    expect(app.opener.opened, isEmpty);
    expect(find.text(PayRentViewModel.sheetUnavailable), findsOneWidget);
    expect(find.text('Reprendre'), findsNothing);
    expect(find.text('Annuler'), findsOneWidget);
  });

  testWidgets('fenêtre à 320 px : boutons courts sans débordement', (
    tester,
  ) async {
    final sheet = FakePaymentSheet(outcome: const PaymentSheetCanceled());
    await openPayment(
      tester,
      handler: _sheetApi,
      paymentSheet: sheet,
      size: const Size(320, 1800),
    );
    await _payNow(tester);
    expect(find.text('Reprendre'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

const payLease = '01a24d16-88da-72a2-89dd-24d63e1a7378';
const payDecember = '01a24d18-ded6-715b-955f-c2066e226b42';
const payPayment = '01a24d29-b7ad-72a9-ab44-f3ec36f6ef80';
final uuidPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);
final payRest = Formatters.money(35000, currency: 'EUR');

Object? payApi(RecordedCall call) => switch ((call.method, call.path)) {
  ('GET', '/tenant/rent/installments') => apiFixture(
    'tenant/installments_december',
  ),
  ('GET', '/tenant/rent/installments/$payDecember') => apiFixture(
    'tenant/installment_partial_paid',
  ),
  ('GET', '/tenant/rent/payments') => apiFixture('tenant/payments_partial'),
  ('GET', '/tenant/online-payments/options') => apiFixture(
    'tenant/online_payment_options',
  ),
  ('POST', '/tenant/online-payments') => apiFixture(
    'tenant/online_payment_created',
  ),
  ('GET', '/tenant/online-payments/$payPayment') => apiFixture(
    'tenant/online_payment_created',
  ),
  ('POST', '/tenant/online-payments/$payPayment/cancel') => apiFixture(
    'tenant/online_payment_cancelled',
  ),
  _ => tenantApi(call),
};

Future<void> tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<Harness> openPayment(
  WidgetTester tester, {
  FakeHandler handler = payApi,
  Set<String> paymentHosts = const {'pay.fake.invalid'},
  FakePaymentSheet? paymentSheet,
  Size size = const Size(390, 1800),
}) async {
  final app = await pumpApp(
    tester,
    handler: handler,
    location: RouteName.tenantRent,
    size: size,
    paymentHosts: paymentHosts,
    paymentSheet: paymentSheet,
  );
  await tester.tap(find.text('Loyer de décembre 2026').first);
  await tester.pumpAndSettle();
  await tapText(tester, 'Payer le reste');
  return app;
}

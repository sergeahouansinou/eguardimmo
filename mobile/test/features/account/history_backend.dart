import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';
import 'security_backend.dart';

const pendingPaymentId = '01a29fba-eb1c-7258-ac73-8565e69b2605';

String inDays(int days) =>
    Formatters.isoDate(DateTime.now().add(Duration(days: days)));

String hoursFromNow(int hours) => DateTime.now()
    .add(Duration(hours: hours))
    .toUtc()
    .toIso8601String()
    .replaceFirst(RegExp(r'\.\d+Z$'), '+00:00');

Map<String, Object?> historyBooking({
  required String id,
  required String status,
  required String title,
  required int from,
  required int to,
  String city = 'Lyon',
  String host = 'Agence Rhône Immo',
  String policy = 'moderate',
  int? refundPercent,
  int? refundEstimate,
  int? refund,
  int nights = 3,
  int total = 27000,
}) =>
    Fixtures.booking(
        id: id,
        status: status,
        checkIn: inDays(from),
        checkOut: inDays(to),
        reference: 'SB-2026-${id.substring(id.length - 6)}',
        expiresAt: hoursFromNow(48),
        refund: refund == null ? null : Fixtures.money(refund),
      )
      ..['listing'] = {
        'ref': Fixtures.listingRef,
        'title': title,
        'city': city,
        'neighbourhood': null,
        'host': {'name': host},
      }
      ..['nights'] = nights
      ..['nightly'] = Fixtures.money(total ~/ nights)
      ..['subtotal'] = Fixtures.money(total)
      ..['service_fee'] = Fixtures.money(0)
      ..['total'] = Fixtures.money(total)
      ..['cancellation_policy'] = policy
      ..['refund_percent'] = refundPercent
      ..['refund_estimate'] = refundEstimate == null
          ? null
          : Fixtures.money(refundEstimate);

List<Map<String, Object?>> defaultBookings() => [
  historyBooking(
    id: '0193a5e3-0000-7000-8000-0000000000a4',
    status: 'pending_payment',
    title: 'Villa avec jardin',
    city: 'Limeil-Brévannes',
    host: 'Bois Fleuri',
    from: 14,
    to: 21,
    nights: 7,
    total: 138600,
    policy: 'strict',
    refundPercent: 50,
    refundEstimate: 0,
  ),
  historyBooking(
    id: '0193a5e3-0000-7000-8000-0000000000a3',
    status: 'confirmed',
    title: 'Studio meublé',
    city: 'Champs-sur-Marne',
    host: 'Agence Mandat Sud',
    from: 10,
    to: 13,
    refundPercent: 100,
    refundEstimate: 27000,
  ),
  historyBooking(
    id: '0193a5e3-0000-7000-8000-0000000000a2',
    status: 'completed',
    title: 'Appartement T2',
    city: 'Boissy-Saint-Léger',
    host: 'UNS Immobilier',
    from: -60,
    to: -58,
    nights: 2,
    total: 19000,
    policy: 'flexible',
  ),
  historyBooking(
    id: '0193a5e3-0000-7000-8000-0000000000a1',
    status: 'cancelled',
    title: 'Studio lumineux',
    city: 'Carrières-sous-Poissy',
    host: 'Agence Mandat Sud',
    from: -20,
    to: -18,
    nights: 2,
    total: 23100,
    policy: 'flexible',
    refund: 23100,
  ),
];

/// Faux serveur des écrans 49 à 52 : mêmes réponses que les vraies routes
/// (fixtures capturées sur le backend), et journal des appels.
class HistoryBackend({
  var List<Map<String, Object?>>? bookings,
  final String payments = 'account/online_payments',
  final String visits = 'account/visit_requests',
  final Object? bookingsFailure,
  final Object? installmentsFailure,
  final int cancelStatus = 200,
}) {
  final List<RecordedCall> log = [];
  late final List<Map<String, Object?>> _bookings =
      bookings ?? defaultBookings();

  List<RecordedCall> calls(String method, String path) => [
    for (final call in log)
      if (call.method == method && call.path == path) call,
  ];

  Object? handle(RecordedCall call) {
    log.add(call);
    final path = call.path;
    if (call.method == 'GET') {
      switch (path) {
        case '/marketplace/bookings':
          return bookingsFailure ?? Fixtures.page(_bookings);
        case '/marketplace/visit-requests':
          return apiFixture(visits);
        case '/tenant/online-payments':
          return apiFixture(payments);
        case '/tenant/rent/installments':
          return installmentsFailure ?? tenantApi(call);
        case '/tenant/leases':
          return tenantApi(call);
      }
    }
    if (call.method == 'POST') {
      if (path == '/tenant/online-payments/$pendingPaymentId/cancel') {
        final cancelled = apiObject('tenant/online_payment_cancelled');
        return {
          'data': {
            ...cancelled['data']! as Map<String, Object?>,
            'id': pendingPaymentId,
          },
        };
      }
      if (path.startsWith('/marketplace/bookings/') &&
          path.endsWith('/cancel')) {
        if (cancelStatus != 200) {
          return problem(
            cancelStatus,
            'booking_not_cancellable',
            'Cette réservation ne peut plus être annulée.',
          );
        }
        final id = path.split('/')[3];
        final source = _bookings.firstWhere((booking) => booking['id'] == id);
        final cancelled = {
          ...source,
          'status': 'cancelled',
          'payment': null,
          'expires_at': null,
          'cancelled_at': '2026-11-15T12:00:00+00:00',
          'cancel_reason': 'traveler_cancelled',
          'refund': source['status'] == 'confirmed'
              ? source['refund_estimate']
              : null,
          'refund_percent': null,
          'refund_estimate': null,
        };
        _bookings[_bookings.indexOf(source)] = cancelled;
        return {'data': cancelled};
      }
    }
    return tenantApi(call);
  }
}

Future<Harness> openHistory(
  WidgetTester tester,
  String location,
  HistoryBackend backend, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpAccountWith(
  tester,
  location,
  backend.handle,
  size: size,
  textScale: textScale,
);

Future<void> tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).first);
  await tester.pump();
  await tester.tap(find.text(label).first);
  await settle(tester);
}

Future<void> tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(PlancheTextButton, label);
  await tester.tap(button);
  await settle(tester);
}

import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/tenant/viewmodels/pay_rent_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

const _lease = '01a24d16-88da-72a2-89dd-24d63e1a7378';
const _december = '01a24d18-ded6-715b-955f-c2066e226b42';
const _payment = '01a24d29-b7ad-72a9-ab44-f3ec36f6ef80';
final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);
final _rest = Formatters.money(35000, currency: 'EUR');

Object? _payApi(RecordedCall call) => switch ((call.method, call.path)) {
  ('GET', '/tenant/rent/installments') => apiFixture(
    'tenant/installments_december',
  ),
  ('GET', '/tenant/rent/installments/$_december') => apiFixture(
    'tenant/installment_partial_paid',
  ),
  ('GET', '/tenant/rent/payments') => apiFixture('tenant/payments_partial'),
  ('GET', '/tenant/online-payments/options') => apiFixture(
    'tenant/online_payment_options',
  ),
  ('POST', '/tenant/online-payments') => apiFixture(
    'tenant/online_payment_created',
  ),
  ('GET', '/tenant/online-payments/$_payment') => apiFixture(
    'tenant/online_payment_created',
  ),
  ('POST', '/tenant/online-payments/$_payment/cancel') => apiFixture(
    'tenant/online_payment_cancelled',
  ),
  _ => tenantApi(call),
};

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<Harness> _openPayment(
  WidgetTester tester, {
  FakeHandler handler = _payApi,
  Set<String> paymentHosts = const {'pay.fake.invalid'},
}) async {
  final app = await pumpApp(
    tester,
    handler: handler,
    location: RouteName.tenantRent,
    size: const Size(390, 1800),
    paymentHosts: paymentHosts,
  );
  await tester.tap(find.text('Loyer de décembre 2026').first);
  await tester.pumpAndSettle();
  await _tap(tester, 'Payer le reste');
  return app;
}

void main() {
  testWidgets(
    'payer : sélection, confirmation, paiement créé et page ouverte',
    (tester) async {
      final app = await _openPayment(tester);
      expect(
        app.router.current,
        const AppLocation(RouteName.tenantPayRent, ResourceArgs(_lease)),
      );
      expect(app.api.calls.last.query, {'lease': _lease});
      expect(find.text('Carte bancaire'), findsOneWidget);

      await _tap(tester, 'Continuer');
      expect(find.text('Confirmer le paiement'), findsOneWidget);
      await _tap(tester, 'Payer $_rest');

      final post = app.api.calls.singleWhere(
        (c) => c.method == 'POST' && c.path == '/tenant/online-payments',
      );
      final body = post.body! as Map<String, Object?>;
      expect(body['lease'], _lease);
      expect(body['installments'], [_december]);
      expect(body['method'], 'card');
      expect(_uuid.hasMatch(body['client_id']! as String), isTrue);
      expect(app.opener.opened.single.host, 'pay.fake.invalid');
      expect(find.text('En attente de paiement'), findsOneWidget);
      expect(find.text('Ouvrir la page de paiement'), findsOneWidget);
    },
  );

  testWidgets('payer : aucune échéance cochée, rien n’est envoyé', (
    tester,
  ) async {
    final app = await _openPayment(tester);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await _tap(tester, 'Continuer');
    expect(
      find.text('Sélectionnez au moins une échéance à régler.'),
      findsOneWidget,
    );
    expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);
  });

  testWidgets('payer : paiement déjà en cours annoncé par le serveur', (
    tester,
  ) async {
    var cancelled = false;
    final app = await _openPayment(
      tester,
      handler: (call) {
        if (call.method == 'POST' && call.path.endsWith('/cancel')) {
          cancelled = true;
        }
        return call.path == '/tenant/online-payments/options' && !cancelled
            ? apiFixture('tenant/online_payment_options_in_progress')
            : _payApi(call);
      },
    );
    expect(
      find.text(
        'Un paiement en ligne est déjà en cours pour ces échéances : reprenez-le ou annulez-le.',
      ),
      findsOneWidget,
    );
    expect(find.text('Continuer'), findsNothing);
    expect(find.text('Paiement en cours'), findsOneWidget);

    await _tap(tester, 'Reprendre');
    expect(find.text('En attente de paiement'), findsWidgets);
    await _tap(tester, 'Ouvrir la page de paiement');
    expect(app.opener.opened.single.host, 'pay.fake.invalid');

    await _tap(tester, 'Annuler le paiement');
    expect(app.api.calls.last.path, '/tenant/online-payments/$_payment/cancel');
    expect(
      tester.getRect(find.byType(SnackBar)).bottom,
      lessThanOrEqualTo(
        tester.getRect(find.text('Faire un nouveau paiement')).top,
      ),
    );
    await _tap(tester, 'Faire un nouveau paiement');
    expect(find.text('Continuer'), findsOneWidget);
    expect(find.text('Paiement en cours'), findsNothing);
    expect(app.api.calls.where((c) => c.method == 'POST'), hasLength(1));
  });

  testWidgets('payer : colocataire en train de payer, message explicite', (
    tester,
  ) async {
    await _openPayment(
      tester,
      handler: (call) => call.path == '/tenant/online-payments/options'
          ? (() {
              final body =
                  apiFixture('tenant/online_payment_options_in_progress')!
                      as Map<String, Object?>;
              final data = {...body['data']! as Map<String, Object?>};
              data['in_progress'] = <Object?>[];
              return {'data': data};
            })()
          : _payApi(call),
    );
    expect(
      find.text(
        'Un autre occupant du bail est en train de régler ces échéances.',
      ),
      findsOneWidget,
    );
    expect(find.text('Reprendre'), findsNothing);
  });

  testWidgets('payer : refus du serveur affiché, aucun résultat inventé', (
    tester,
  ) async {
    const detail =
        'Une de ces échéances fait déjà l’objet d’un paiement en cours.';
    final app = await _openPayment(
      tester,
      handler: (call) =>
          call.method == 'POST' && call.path == '/tenant/online-payments'
          ? problem(409, 'payment_installments_in_progress', detail)
          : _payApi(call),
    );
    await _tap(tester, 'Continuer');
    await _tap(tester, 'Payer $_rest');
    expect(find.textContaining('paiement en cours'), findsOneWidget);
    expect(find.text('En attente de paiement'), findsNothing);
    expect(app.opener.opened, isEmpty);
  });

  testWidgets('payer : annulation confirmée par le serveur', (tester) async {
    await _openPayment(tester);
    await _tap(tester, 'Continuer');
    await _tap(tester, 'Payer $_rest');
    await _tap(tester, 'Annuler le paiement');
    expect(find.text('Paiement annulé'), findsOneWidget);
    expect(find.text('Faire un nouveau paiement'), findsOneWidget);
    expect(find.text('Ouvrir la page de paiement'), findsNothing);
  });

  testWidgets('payer : page hors liste blanche jamais ouverte', (tester) async {
    final app = await _openPayment(
      tester,
      paymentHosts: {'checkout.example.com'},
    );
    await _tap(tester, 'Continuer');
    await _tap(tester, 'Payer $_rest');
    expect(app.opener.opened, isEmpty);
    expect(find.text(PayRentViewModel.redirectRefused), findsOneWidget);
    expect(find.text('Ouvrir la page de paiement'), findsNothing);
  });

  testWidgets('payer : reprise vers une page hors liste blanche refusée', (
    tester,
  ) async {
    final app = await _openPayment(
      tester,
      paymentHosts: {'checkout.example.com'},
      handler: (call) => call.path == '/tenant/online-payments/options'
          ? apiFixture('tenant/online_payment_options_in_progress')
          : _payApi(call),
    );
    await _tap(tester, 'Reprendre');
    expect(app.opener.opened, isEmpty);
    expect(find.text(PayRentViewModel.redirectRefused), findsOneWidget);
    expect(find.text('Ouvrir la page de paiement'), findsNothing);
  });

  testWidgets('payer : double appui, une seule demande envoyée', (
    tester,
  ) async {
    final app = await _openPayment(tester);
    await _tap(tester, 'Continuer');
    final button = find.text('Payer $_rest');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(
      app.api.calls.where(
        (c) => c.method == 'POST' && c.path == '/tenant/online-payments',
      ),
      hasLength(1),
    );
  });

  testWidgets('payer : après une panne réseau, même client_id renvoyé', (
    tester,
  ) async {
    var posts = 0;
    final app = await _openPayment(
      tester,
      handler: (call) =>
          call.method == 'POST' &&
              call.path == '/tenant/online-payments' &&
              posts++ == 0
          ? networkFailure()
          : _payApi(call),
    );
    await _tap(tester, 'Continuer');
    await _tap(tester, 'Payer $_rest');
    expect(find.text('En attente de paiement'), findsNothing);
    expect(app.opener.opened, isEmpty);
    await _tap(tester, 'Payer $_rest');

    final ids = [
      for (final call in app.api.calls)
        if (call.method == 'POST' && call.path == '/tenant/online-payments')
          (call.body! as Map<String, Object?>)['client_id'],
    ];
    expect(ids, hasLength(2));
    expect(ids.toSet(), hasLength(1));
    expect(find.text('En attente de paiement'), findsOneWidget);
  });
}

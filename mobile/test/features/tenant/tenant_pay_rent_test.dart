import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/tenant/viewmodels/pay_rent_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import 'pay_rent_helpers.dart';

void main() {
  testWidgets(
    'payer : sélection, confirmation, paiement créé et page ouverte',
    (tester) async {
      final app = await openPayment(tester);
      expect(
        app.router.current,
        const AppLocation(RouteName.tenantPayRent, ResourceArgs(payLease)),
      );
      expect(app.api.calls.last.query, {'lease': payLease});
      expect(find.text('Carte bancaire'), findsOneWidget);

      await tapText(tester, 'Continuer');
      expect(find.text('Confirmer le paiement'), findsOneWidget);
      await tapText(tester, 'Payer $payRest');

      final post = app.api.calls.singleWhere(
        (c) => c.method == 'POST' && c.path == '/tenant/online-payments',
      );
      final body = post.body! as Map<String, Object?>;
      expect(body['lease'], payLease);
      expect(body['installments'], [payDecember]);
      expect(body['method'], 'card');
      expect(uuidPattern.hasMatch(body['client_id']! as String), isTrue);
      expect(app.opener.opened.single.host, 'pay.fake.invalid');
      expect(find.text('En attente de paiement'), findsOneWidget);
      expect(find.text('Reprendre'), findsOneWidget);
    },
  );

  testWidgets('payer : aucune échéance cochée, rien n’est envoyé', (
    tester,
  ) async {
    final app = await openPayment(tester);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tapText(tester, 'Continuer');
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
    final app = await openPayment(
      tester,
      handler: (call) {
        if (call.method == 'POST' && call.path.endsWith('/cancel')) {
          cancelled = true;
        }
        return call.path == '/tenant/online-payments/options' && !cancelled
            ? apiFixture('tenant/online_payment_options_in_progress')
            : payApi(call);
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

    await tapText(tester, 'Reprendre');
    expect(find.text('En attente de paiement'), findsWidgets);
    await tapText(tester, 'Reprendre');
    expect(app.opener.opened.single.host, 'pay.fake.invalid');

    await tapText(tester, 'Annuler');
    expect(
      app.api.calls.last.path,
      '/tenant/online-payments/$payPayment/cancel',
    );
    expect(
      tester.getRect(find.byType(SnackBar)).bottom,
      lessThanOrEqualTo(tester.getRect(find.text('Nouveau paiement')).top),
    );
    await tapText(tester, 'Nouveau paiement');
    expect(find.text('Continuer'), findsOneWidget);
    expect(find.text('Paiement en cours'), findsNothing);
    expect(app.api.calls.where((c) => c.method == 'POST'), hasLength(1));
  });

  testWidgets('payer : colocataire en train de payer, message explicite', (
    tester,
  ) async {
    await openPayment(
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
          : payApi(call),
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
    final app = await openPayment(
      tester,
      handler: (call) =>
          call.method == 'POST' && call.path == '/tenant/online-payments'
          ? problem(409, 'payment_installments_in_progress', detail)
          : payApi(call),
    );
    await tapText(tester, 'Continuer');
    await tapText(tester, 'Payer $payRest');
    expect(find.textContaining('paiement en cours'), findsOneWidget);
    expect(find.text('En attente de paiement'), findsNothing);
    expect(app.opener.opened, isEmpty);
  });

  testWidgets('payer : annulation confirmée par le serveur', (tester) async {
    await openPayment(tester);
    await tapText(tester, 'Continuer');
    await tapText(tester, 'Payer $payRest');
    await tapText(tester, 'Annuler');
    expect(find.text('Paiement annulé'), findsOneWidget);
    expect(find.text('Nouveau paiement'), findsOneWidget);
    expect(find.text('Reprendre'), findsNothing);
  });

  testWidgets('payer : page hors liste blanche jamais ouverte', (tester) async {
    final app = await openPayment(
      tester,
      paymentHosts: {'checkout.example.com'},
    );
    await tapText(tester, 'Continuer');
    await tapText(tester, 'Payer $payRest');
    expect(app.opener.opened, isEmpty);
    expect(find.text(PayRentViewModel.redirectRefused), findsOneWidget);
    expect(find.text('Reprendre'), findsNothing);
  });

  testWidgets('payer : reprise vers une page hors liste blanche refusée', (
    tester,
  ) async {
    final app = await openPayment(
      tester,
      paymentHosts: {'checkout.example.com'},
      handler: (call) => call.path == '/tenant/online-payments/options'
          ? apiFixture('tenant/online_payment_options_in_progress')
          : payApi(call),
    );
    await tapText(tester, 'Reprendre');
    expect(app.opener.opened, isEmpty);
    expect(find.text(PayRentViewModel.redirectRefused), findsOneWidget);
    expect(find.text('Reprendre'), findsNothing);
  });

  testWidgets('payer : double appui, une seule demande envoyée', (
    tester,
  ) async {
    final app = await openPayment(tester);
    await tapText(tester, 'Continuer');
    final button = find.text('Payer $payRest');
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
    final app = await openPayment(
      tester,
      handler: (call) =>
          call.method == 'POST' &&
              call.path == '/tenant/online-payments' &&
              posts++ == 0
          ? networkFailure()
          : payApi(call),
    );
    await tapText(tester, 'Continuer');
    await tapText(tester, 'Payer $payRest');
    expect(find.text('En attente de paiement'), findsNothing);
    expect(app.opener.opened, isEmpty);
    await tapText(tester, 'Payer $payRest');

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

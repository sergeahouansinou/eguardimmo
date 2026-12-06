import 'dart:async';

import 'package:eguardimmo/core/security/payment_redirect_policy.dart';
import 'package:eguardimmo/features/tenant/models/online_payment.dart';
import 'package:eguardimmo/features/tenant/services/tenant_payments_service.dart';
import 'package:eguardimmo/features/tenant/viewmodels/pay_rent_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';

const _lease = '01a24d16-88da-72a2-89dd-24d63e1a7378';
const _payment = '01a24d29-b7ad-72a9-ab44-f3ec36f6ef80';

void main() {
  test('un statut reçu après l’annulation ne la remplace pas', () async {
    final pendingStatus = Completer<Object?>();
    final api = FakeApiClient(
      (call) => switch ((call.method, call.path)) {
        ('GET', '/tenant/online-payments/options') => apiFixture(
          'tenant/online_payment_options',
        ),
        ('POST', '/tenant/online-payments') => apiFixture(
          'tenant/online_payment_created',
        ),
        ('GET', '/tenant/online-payments/$_payment') => pendingStatus.future,
        ('POST', '/tenant/online-payments/$_payment/cancel') => apiFixture(
          'tenant/online_payment_cancelled',
        ),
        _ => null,
      },
    );
    final viewModel = PayRentViewModel(
      TenantPaymentsService(api),
      _lease,
      redirects: const PaymentRedirectPolicy({'pay.fake.invalid'}),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.pay();
    expect(viewModel.payment!.status, OnlinePaymentStatus.pending);

    final refresh = viewModel.refreshStatus();
    await viewModel.cancel();
    pendingStatus.complete(apiFixture('tenant/online_payment_created'));
    await refresh;

    expect(viewModel.payment!.status, OnlinePaymentStatus.cancelled);
    expect(viewModel.statusError, isNull);
  });

  test('échec de lecture du statut : signalé, jamais avalé', () async {
    final api = FakeApiClient(
      (call) => switch ((call.method, call.path)) {
        ('GET', '/tenant/online-payments/options') => apiFixture(
          'tenant/online_payment_options',
        ),
        ('POST', '/tenant/online-payments') => apiFixture(
          'tenant/online_payment_created',
        ),
        ('GET', '/tenant/online-payments/$_payment') => networkFailure(),
        _ => null,
      },
    );
    final viewModel = PayRentViewModel(
      TenantPaymentsService(api),
      _lease,
      redirects: const PaymentRedirectPolicy({'pay.fake.invalid'}),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.pay();
    await viewModel.refreshStatus();

    expect(viewModel.statusError, networkFailure().message);
    expect(viewModel.payment!.status, OnlinePaymentStatus.pending);
  });
}

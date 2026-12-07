import 'dart:async';

import 'package:eguardimmo/core/security/payment_redirect_policy.dart';
import 'package:eguardimmo/core/services/payment_sheet.dart';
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
      sheet: FakePaymentSheet(),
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
      sheet: FakePaymentSheet(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.pay();
    await viewModel.refreshStatus();

    expect(viewModel.statusError, networkFailure().message);
    expect(viewModel.payment!.status, OnlinePaymentStatus.pending);
  });

  group('fenêtre de paiement', () {
    Future<(PayRentViewModel, FakePaymentSheet, FakeApiClient)> sheetModel(
      PaymentSheetOutcome outcome, {
      String status = 'tenant/online_payment_sheet',
    }) async {
      final api = FakeApiClient(
        (call) => switch ((call.method, call.path)) {
          ('GET', '/tenant/online-payments/options') => apiFixture(
            'tenant/online_payment_options',
          ),
          ('POST', '/tenant/online-payments') => apiFixture(
            'tenant/online_payment_sheet',
          ),
          ('GET', '/tenant/online-payments/$_payment') => apiFixture(status),
          _ => null,
        },
      );
      final sheet = FakePaymentSheet(outcome: outcome);
      final viewModel = PayRentViewModel(
        TenantPaymentsService(api),
        _lease,
        redirects: const PaymentRedirectPolicy({'pay.fake.invalid'}),
        sheet: sheet,
      );
      addTearDown(viewModel.dispose);
      await viewModel.load();
      await viewModel.pay();
      return (viewModel, sheet, api);
    }

    test(
      'validée : statut relu, ni reprise ni annulation avant le webhook',
      () async {
        final (viewModel, sheet, api) = await sheetModel(
          const PaymentSheetCompleted(),
        );
        expect(viewModel.canResume, isTrue);
        await viewModel.openSheet();

        final request = sheet.presented.single;
        expect(request.clientSecret, 'pi_sheet_secret_fixture');
        expect(request.publishableKey, 'pk_test_51TfakePublishable01');
        expect(request.account, 'acct_1TfakeConnect01');
        expect(api.calls.last.path, '/tenant/online-payments/$_payment');
        expect(viewModel.payment!.status, OnlinePaymentStatus.pending);
        expect(viewModel.submitted, isTrue);
        expect(viewModel.canResume, isFalse);
        expect(viewModel.sheetError, isNull);

        await viewModel.openSheet();
        expect(sheet.presented, hasLength(1));
      },
    );

    test('fermée sans payer : reprise possible, aucune erreur', () async {
      final (viewModel, sheet, _) = await sheetModel(
        const PaymentSheetCanceled(),
      );
      await viewModel.openSheet();
      expect(viewModel.canResume, isTrue);
      expect(viewModel.submitted, isFalse);
      expect(viewModel.sheetError, isNull);
      await viewModel.openSheet();
      expect(sheet.presented, hasLength(2));
    });

    test('en échec : message affiché, jamais un succès supposé', () async {
      final (viewModel, _, api) = await sheetModel(const PaymentSheetFailed());
      await viewModel.openSheet();
      expect(viewModel.sheetError, PayRentViewModel.sheetUnavailable);
      expect(viewModel.submitted, isFalse);
      expect(
        api.calls.where((c) => c.path == '/tenant/online-payments/$_payment'),
        isEmpty,
      );
    });

    test('succès confirmé par le serveur : plus rien à reprendre', () async {
      final (viewModel, sheet, _) = await sheetModel(
        const PaymentSheetCompleted(),
        status: 'tenant/online_payment_sheet_succeeded',
      );
      await viewModel.openSheet();
      expect(viewModel.payment!.status, OnlinePaymentStatus.succeeded);
      expect(viewModel.payment!.confirmedAt, isNotNull);
      expect(viewModel.sheetRequest, isNull);
      expect(viewModel.canResume, isFalse);
    });
  });
}

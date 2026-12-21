import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/money/rent/models/payment_commands.dart';
import 'package:eguardimmo/features/agency/money/rent/models/rent_enums.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_read_service.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_write_service.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/lease_rent_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/receipts_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/rent/viewmodels/record_payment_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'rent_fixtures.dart';

const _payment = NewPayment(
  leaseId: leaseId,
  amountMinor: 35000,
  method: PaymentMethod.transfer,
  receivedOn: '2026-12-20',
);

({FakeApiClient api, RentReadService read, RentWriteService writes}) _server(
  RentApi server,
) {
  final api = FakeApiClient(server.call);
  return (api: api, read: RentReadService(api), writes: RentWriteService(api));
}

List<RecordedCall> _posts(FakeApiClient api) =>
    api.calls.where((c) => c.method == 'POST').toList();

void main() {
  group('enregistrement d’un paiement', () {
    test('chemin nominal : paiement renvoyé par le serveur gardé', () async {
      final server = RentApi(
        onWrite: (call) => {
          'data': paymentJson(receipts: {installmentId: 'issued'}),
        },
      );
      final s = _server(server);
      final viewModel = RecordPaymentViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        leaseId: leaseId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull?.lease.currency, 'EUR');
      expect(viewModel.state.dataOrNull?.balance.balance.minor, 35000);
      final result = await viewModel.submit(_payment);
      expect(result, isA<WriteDone>());
      expect(viewModel.recorded?.receipts[installmentId], ReceiptState.issued);
      final call = _posts(s.api).single;
      expect(call.body, containsPair('amount', 35000));
      expect(
        call.body,
        containsPair('idempotency_key', call.headers!['Idempotency-Key']),
      );
    });

    test('refus 422 : erreurs de champ rendues, clé renouvelée', () async {
      var first = true;
      String? firstKey;
      String? secondKey;
      final server = RentApi(
        onWrite: (call) {
          if (first) {
            first = false;
            firstKey = call.headers!['Idempotency-Key'];
            return problem(
              422,
              'validation_failed',
              'Les données sont invalides.',
              fieldErrors: {
                'received_on': ['La date ne peut pas être dans le futur.'],
              },
            );
          }
          secondKey = call.headers!['Idempotency-Key'];
          return {'data': paymentJson()};
        },
      );
      final s = _server(server);
      final viewModel = RecordPaymentViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        leaseId: leaseId,
      );
      await viewModel.load();
      final refused = await viewModel.submit(_payment) as WriteRefused;
      expect(refused.fieldErrors['received_on'], isNotEmpty);
      await viewModel.submit(_payment);
      expect(secondKey, isNot(firstKey));
    });

    test('panne réseau : même demande, même clé au nouvel essai', () async {
      final keys = <String?>[];
      var failing = true;
      final server = RentApi(
        onWrite: (call) {
          keys.add(call.headers!['Idempotency-Key']);
          if (failing) {
            failing = false;
            return networkFailure();
          }
          return {'data': paymentJson(replayed: true)};
        },
      );
      final s = _server(server);
      final viewModel = RecordPaymentViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        leaseId: leaseId,
      );
      await viewModel.load();
      expect(await viewModel.submit(_payment), isA<WriteRefused>());
      expect(await viewModel.submit(_payment), isA<WriteDone>());
      expect(keys.first, keys.last);
      expect(viewModel.recorded?.replayed, isTrue);
    });

    test(
      'sans bail choisi : rien n’est chargé, puis chargé au choix',
      () async {
        final s = _server(RentApi());
        final viewModel = RecordPaymentViewModel(s.read, s.writes, agencyOrgId);
        expect(viewModel.leaseId, isNull);
        await viewModel.chooseLease(leaseId);
        expect(viewModel.state.dataOrNull?.lease.id, leaseId);
      },
    );
  });

  group('bail', () {
    test('solde, échéances récentes triées et génération rapportée', () async {
      final server = RentApi(
        onWrite: (call) => {
          'data': {'created': 2, 'existing': 1},
        },
      );
      final s = _server(server);
      final viewModel = LeaseRentViewModel(
        s.read,
        s.writes,
        agencyOrgId,
        leaseId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull?.balance.balance.minor, 35000);
      await viewModel.generate();
      expect(viewModel.generation?.created, 2);
    });

    test(
      'remboursement sans 2FA : 403 du serveur affiché, aucun succès',
      () async {
        final server = RentApi(onWrite: (call) => twoFactorRequired());
        final s = _server(server);
        final viewModel = LeaseRentViewModel(
          s.read,
          s.writes,
          agencyOrgId,
          leaseId,
        );
        await viewModel.load();
        final result = await viewModel.refundAdvance(
          const RefundCommand(leaseId: leaseId, amountMinor: 5000),
        );
        expect(result, isA<WriteRefused>());
        expect((result as WriteRefused).status, 403);
        expect(result.message, contains('double authentification'));
        expect(viewModel.refund, isNull);
      },
    );
  });

  group('quittances', () {
    test('émission en lot : bilan et rechargement', () async {
      final server = RentApi(
        onWrite: (call) => {
          'data': {
            'issued': 1,
            'failed': [
              {'installment_id': installmentId, 'error': 'PDF indisponible'},
            ],
            'remaining': true,
          },
        },
      );
      final s = _server(server);
      final viewModel = ReceiptsViewModel(s.read, s.writes, agencyOrgId);
      await viewModel.load();
      expect(viewModel.state.dataOrNull?.items.single.number, 'QT-2026-0001');
      await viewModel.issuePending();
      expect(viewModel.report?.failures, hasLength(1));
      expect(viewModel.report?.remaining, isTrue);
    });
  });
}

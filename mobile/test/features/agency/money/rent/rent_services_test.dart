import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/features/agency/money/rent/models/payment_commands.dart';
import 'package:eguardimmo/features/agency/money/rent/models/rent_enums.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_read_service.dart';
import 'package:eguardimmo/features/agency/money/rent/services/rent_write_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'rent_fixtures.dart';

void main() {
  group('lectures', () {
    test('loyers du mois : mois, onglet et toutes les pages', () async {
      final api = FakeApiClient((call) {
        final pageNumber = call.query!['page']! as int;
        return overviewJson(lastPage: 2)
          ..['meta'] = {
            ...(overviewJson(lastPage: 2)['meta']! as Map<String, Object?>),
            'page': pageNumber,
          };
      });
      final overview = await RentReadService(api)
          .overview(agencyOrgId, month: DateTime(2026, 12), tab: 'unpaid');
      expect(api.calls, hasLength(2));
      expect(api.calls.first.path, '$rentBase/overview');
      expect(api.calls.first.query, {
        'month': '2026-12',
        'tab': 'unpaid',
        'page': 1,
        'per_page': 100,
      });
      expect(overview.rows, hasLength(2));
      expect(overview.truncated, isFalse);
    });

    test(
      'échéances : filtres de statut, période et retard envoyés au serveur',
      () async {
        final api = FakeApiClient(RentApi().call);
        await RentReadService(api).installments(
          agencyOrgId,
          status: 'issued',
          dueFrom: DateTime(2026, 12),
          dueTo: DateTime(2026, 12, 31),
          overdue: true,
        );
        expect(api.calls.single.path, '$rentBase/installments');
        expect(api.calls.single.query, {
          'status': 'issued',
          'due_from': '2026-12-01',
          'due_to': '2026-12-31',
          'overdue': 1,
          'per_page': 100,
        });
      },
    );

    test(
      'liste plus longue que le plafond : signalée, jamais tronquée en silence',
      () async {
        final api = FakeApiClient(
          (call) => page([paymentJson()], next: 'curseur-suivant'),
        );
        final read = await RentReadService(api).payments(agencyOrgId);
        expect(read.truncated, isTrue);
        expect(read.items, hasLength(10));
        expect(api.calls, hasLength(10));
      },
    );

    test('identifiant invalide : refusé avant toute requête', () {
      final api = FakeApiClient((call) => null);
      expect(
        () => RentReadService(api).installment(agencyOrgId, '../x'),
        throwsFormatException,
      );
      expect(api.calls, isEmpty);
    });

    test('PDF : téléchargé avec le seul type PDF accepté', () async {
      final api = FakeApiClient(
        (call) => Uint8List.fromList('%PDF-1.4'.codeUnits),
      );
      final service = RentReadService(api);
      final path = service.receiptPath(agencyOrgId, receiptId);
      expect(path, '$rentBase/receipts/$receiptId/download');
      final file = await service.file(path);
      expect(file.contentType, 'application/pdf');
      expect(api.calls.single.body, ApiClient.pdfContentTypes);
      expect(
        service.noticePath(agencyOrgId, installmentId),
        '$rentBase/installments/$installmentId/notice/download',
      );
    });

    test(
      'sélecteur de bail : une page, recherche envoyée au serveur',
      () async {
        final api = FakeApiClient(RentApi().call);
        final read = await RentReadService(api)
            .leaseChoices(agencyOrgId, query: 'Hernandez');
        expect(api.calls.single.query, {'q': 'Hernandez', 'per_page': 30});
        expect(read.items.single.reference, 'BL-2026-71891');
        expect(read.truncated, isFalse);
      },
    );
  });

  group('écritures', () {
    test('paiement : corps, clé en en-tête et dans le corps', () async {
      final api = FakeApiClient(
        (call) => {
          'data': paymentJson(receipts: {installmentId: 'issued'}),
        },
      );
      final payment = await RentWriteService(api).recordPayment(
        agencyOrgId,
        const NewPayment(
          leaseId: leaseId,
          amountMinor: 35000,
          method: PaymentMethod.cheque,
          receivedOn: '2026-12-20',
          reference: 'CHQ-1',
          note: '',
        ),
        idempotencyKey: 'cle-de-test-1',
      );
      final call = api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '$rentBase/payments');
      expect(call.headers, {'Idempotency-Key': 'cle-de-test-1'});
      expect(call.body, {
        'lease_id': leaseId,
        'amount': 35000,
        'method': 'cheque',
        'received_on': '2026-12-20',
        'reference': 'CHQ-1',
        'idempotency_key': 'cle-de-test-1',
      });
      expect(payment.receipts[installmentId], ReceiptState.issued);
    });

    test(
      'annulations : motif envoyé, ressource relue depuis la réponse',
      () async {
        final api = FakeApiClient((call) {
          if (call.path.endsWith('/payments/$paymentId/cancel')) {
            return {'data': paymentJson(status: 'cancelled')};
          }
          return {
            'data': installmentJson(
              status: 'cancelled',
              cancelledOn: '2026-12-21',
            ),
          };
        });
        final writes = RentWriteService(api);
        final payment = await writes.cancelPayment(
          agencyOrgId,
          paymentId,
          'Erreur de saisie',
          idempotencyKey: 'cle-de-test-2',
        );
        final installment = await writes.cancelInstallment(
          agencyOrgId,
          installmentId,
          'Bail résilié',
          idempotencyKey: 'cle-de-test-3',
        );
        expect(payment.isCancelled, isTrue);
        expect(installment.status, InstallmentStatus.cancelled);
        expect(api.calls.first.body, {'reason': 'Erreur de saisie'});
        expect(
          api.calls.last.path,
          '$rentBase/installments/$installmentId/cancel',
        );
        expect(api.calls.last.body, {'reason': 'Bail résilié'});
      },
    );

    test('émissions en lot et génération', () async {
      final api = FakeApiClient((call) {
        if (call.path.endsWith('/generate')) {
          return {
            'data': {'created': 1, 'existing': 2},
          };
        }
        return {
          'data': {'issued': 3, 'failed': <Object?>[], 'remaining': false},
        };
      });
      final writes = RentWriteService(api);
      final due = await writes.issueDueNotices(
        agencyOrgId,
        idempotencyKey: 'cle-de-test-4',
      );
      final pending = await writes.issuePendingReceipts(
        agencyOrgId,
        idempotencyKey: 'cle-de-test-5',
      );
      final generated = await writes.generateInstallments(
        agencyOrgId,
        leaseId,
        idempotencyKey: 'cle-de-test-6',
      );
      expect(due.issued, 3);
      expect(pending.remaining, isFalse);
      expect(generated.created, 1);
      expect(api.calls[0].path, '$rentBase/installments/issue-due');
      expect(api.calls[0].body, {'limit': 50});
      expect(api.calls[1].path, '$rentBase/receipts/issue-pending');
      expect(
        api.calls[2].path,
        '$rentBase/leases/$leaseId/installments/generate',
      );
    });

    test(
      'remboursement d’avance : montant entier, date et référence facultatives',
      () async {
        final api = FakeApiClient(
          (call) => {
            'data': {
              'id': '01a24d23-dd88-7000-8000-000000000002',
              'lease_id': leaseId,
              'amount': money(5000),
              'refunded_on': '2026-12-21',
              'source': 'advance',
              'slices': 1,
              'replayed': false,
            },
          },
        );
        final result = await RentWriteService(api).refundAdvance(
          agencyOrgId,
          const RefundCommand(leaseId: leaseId, amountMinor: 5000),
          idempotencyKey: 'cle-de-test-7',
        );
        expect(result.slices, 1);
        expect(api.calls.single.path, '$rentBase/leases/$leaseId/refunds');
        expect(api.calls.single.body, {'amount': 5000});
        expect(api.calls.single.headers, {'Idempotency-Key': 'cle-de-test-7'});
      },
    );
  });
}

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/maintenance/detail/models/detail_commands.dart';
import 'package:eguardimmo/features/agency/maintenance/detail/models/quote_line.dart';
import 'package:eguardimmo/features/agency/maintenance/detail/services/intervention_work_service.dart';
import 'package:eguardimmo/features/agency/maintenance/detail/viewmodels/intervention_work_actions.dart';
import 'package:eguardimmo/features/agency/models/intervention_commands.dart';
import 'package:eguardimmo/features/agency/models/intervention_detail.dart';
import 'package:eguardimmo/features/agency/services/agency_maintenance_service.dart';
import 'package:eguardimmo/features/agency/viewmodels/agency_intervention_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_actions_api.dart';
import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const _visitId = '01a29877-5d5f-7014-8fce-493d572f1f6f';
const _quoteId = '01a29877-64d1-739f-8887-ad51450e1d28';
const _invoiceId = '01a29877-a734-73ad-99e4-1c32215aee45';
const _allocationId = '01a29877-a984-717e-8df9-c1ff0fb8087c';
const _fileId = '01a29877-627c-71f7-8a13-79315fed6759';
const _paymentId = '01a29877-a984-717e-8df9-c1ff0fb80999';

Future<
  (
    FakeApiClient,
    ActionsApi,
    AgencyInterventionViewModel,
    InterventionWorkActions,
  )
>
_open() async {
  final server = ActionsApi()
    ..detail = apiFixture('agency/intervention_invoiced');
  final api = FakeApiClient(server.call);
  final viewModel = AgencyInterventionViewModel(
    AgencyMaintenanceService(api),
    agencyOrgId,
    interventionId,
  );
  await viewModel.load();
  return (
    api,
    server,
    viewModel,
    InterventionWorkActions(viewModel, InterventionWorkService(api)),
  );
}

List<RecordedCall> _writes(FakeApiClient api) =>
    api.calls.where((c) => c.method != 'GET').toList();

void main() {
  group('statut de l’intervention', () {
    test('engager, terminer, clôturer, rouvrir : corps et version', () async {
      final (api, _, viewModel, _) = await _open();
      await viewModel.engage(
        const EngageCommand(basis: EngageBasis.emergency, reason: 'Fuite'),
      );
      await viewModel.complete(
        CompleteCommand(completedOn: DateTime(2026, 12, 21), note: 'Réparé'),
      );
      await viewModel.close(const CloseCommand(noInvoiceReason: 'Geste'));
      await viewModel.reopen();
      final writes = _writes(api);
      expect(writes.map((c) => c.path), [
        '$interventionPath/engage',
        '$interventionPath/complete',
        '$interventionPath/close',
        '$interventionPath/reopen',
      ]);
      expect(writes[0].body, {
        'lock_version': 8,
        'basis': 'emergency',
        'reason': 'Fuite',
      });
      expect(writes[1].body, {
        'lock_version': 8,
        'completed_on': '2026-12-21',
        'note': 'Réparé',
      });
      expect(writes[2].body, {'lock_version': 8, 'no_invoice_reason': 'Geste'});
      expect(writes[3].body, {'lock_version': 8});
      for (final write in writes) {
        expect(write.headers!['Idempotency-Key'], isNotEmpty);
      }
    });

    test('modifier : PATCH partiel avec la lock_version', () async {
      final (api, _, viewModel, _) = await _open();
      await viewModel.update({'room': 'Cuisine'});
      final patch = api.calls.singleWhere((c) => c.method == 'PATCH');
      expect(patch.path, interventionPath);
      expect(patch.body, {'lock_version': 8, 'room': 'Cuisine'});
    });

    test('409 fiche modifiée : la fiche est relue', () async {
      final (api, server, viewModel, _) = await _open();
      server.script['POST /interventions/$interventionId/reopen'] = [
        apiProblem('agency/problem_stale_version', status: 409),
      ];
      final before = api.calls.where((c) => c.method == 'GET').length;
      final result = await viewModel.reopen();
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).status, 409);
      expect(api.calls.where((c) => c.method == 'GET').length, before + 1);
    });
  });

  group('visites', () {
    test('planifier : date, créneau, présence et contact', () async {
      final (api, _, _, work) = await _open();
      final command = VisitCommand(
        scheduledOn: DateTime(2026, 12, 23),
        slot: VisitSlot.afternoon,
        presenceRequired: true,
        contactName: 'Jean',
        contactPhone: '+33 6 12 34 56 78',
      );
      expect(await work.createVisit(command), isA<WriteDone>());
      final post = _writes(api).single;
      expect(post.path, '$interventionPath/visits');
      expect(post.body, {
        'scheduled_on': '2026-12-23',
        'slot': 'afternoon',
        'presence_required': true,
        'contact_name': 'Jean',
        'contact_phone': '+33 6 12 34 56 78',
      });
      expect(post.headers?['Idempotency-Key'], isNull);
    });

    test('contre-proposer, confirmer, faite, absent, annuler', () async {
      final (api, _, _, work) = await _open();
      await work.counterVisit(
        _visitId,
        VisitCommand(
          scheduledOn: DateTime(2026, 12, 24),
          slot: VisitSlot.evening,
        ),
      );
      await work.confirmVisit(_visitId);
      await work.completeVisit(_visitId);
      await work.markNoShow(_visitId);
      await work.cancelVisit(_visitId);
      final writes = _writes(api);
      final base = '$interventionPath/visits/$_visitId';
      expect(writes.map((c) => '${c.method} ${c.path}'), [
        'PATCH $base',
        'POST $base/confirm',
        'POST $base/done',
        'POST $base/no-show',
        'POST $base/cancel',
      ]);
      expect(writes.first.body, {
        'scheduled_on': '2026-12-24',
        'slot': 'evening',
        'presence_required': false,
        'contact_name': null,
        'contact_phone': null,
      });
    });
  });

  group('devis', () {
    final draft = QuoteDraft(
      reference: 'DEV-9',
      kind: QuoteKind.initial,
      issuedOn: DateTime(2026, 12, 21),
      fileId: _fileId,
      lines: const [
        QuoteLineDraft(
          label: 'Joint',
          quantityMilli: 2500,
          unitPrice: 1000,
          taxRateKey: 'fr_vat_normal',
          taxRatePcm: 20000,
        ),
      ],
    );

    test('créer, modifier, soumettre, refuser', () async {
      final (api, _, _, work) = await _open();
      final service = InterventionWorkService(api);
      await service.createQuote(agencyOrgId, interventionId, draft);
      await service.updateQuote(agencyOrgId, interventionId, _quoteId, draft);
      await work.submitQuote(_quoteId);
      await work.refuseQuote(_quoteId);
      final writes = _writes(api);
      expect(writes.map((c) => '${c.method} ${c.path}'), [
        'POST $interventionPath/quotes',
        'PATCH $interventionPath/quotes/$_quoteId',
        'POST $interventionPath/quotes/$_quoteId/submit',
        'POST $interventionPath/quotes/$_quoteId/refuse',
      ]);
      expect(writes.first.body, draft.toJson());
      expect((writes.first.body! as Map)['file_id'], _fileId);
    });

    test('pièce actuelle d’un devis lue sur la soumission', () async {
      final api = FakeApiClient((call) {
        if (call.path.endsWith('/quotes/$_quoteId/submission')) {
          return {
            'data': {
              'quote': {'file_id': _fileId},
            },
          };
        }
        return null;
      });
      expect(
        await InterventionWorkService(api).quoteFileId(agencyOrgId, _quoteId),
        _fileId,
      );
    });
  });

  group('factures', () {
    test('créer : clé d’idempotence dans le corps, pas en en-tête', () async {
      final (api, _, _, _) = await _open();
      final draft = InvoiceDraft(
        number: 'F-9',
        invoiceOn: DateTime(2026, 12, 21),
        fileId: _fileId,
        taxes: const [
          InvoiceTaxDraft(taxRateKey: 'fr_vat_normal', base: 2500, tax: 500),
        ],
      );
      await InterventionWorkService(api).createInvoice(
        agencyOrgId,
        interventionId,
        draft,
        idempotencyKey: 'k-1',
      );
      final post = _writes(api).single;
      expect(post.path, '$interventionPath/invoices');
      expect((post.body! as Map)['idempotency_key'], 'k-1');
      expect(post.headers?['Idempotency-Key'], isNull);
    });

    test('imputer, régler, annuler : corps et clés dans le corps', () async {
      final (api, _, _, work) = await _open();
      await work.allocate(
        _invoiceId,
        const AllocationCommand(
          target: AllocationTarget.deposit,
          share: 1500,
          wearBasisPoints: 2000,
          note: 'Vétusté',
        ),
      );
      await work.pay(
        _invoiceId,
        PaymentCommand(
          amount: 3000,
          method: PaymentMethod.transfer,
          paidOn: DateTime(2026, 12, 21),
          reference: 'VIR-1',
          ownFundsAdvance: true,
        ),
      );
      await work.cancelAllocation(_allocationId);
      await work.cancelPayment(_paymentId);
      await work.cancelInvoice(_invoiceId);
      final writes = _writes(api);
      final base = '$interventionPath/invoices/$_invoiceId';
      expect(writes.map((c) => c.path), [
        '$base/allocations',
        '$base/payments',
        '/org/$agencyOrgId/allocations/$_allocationId/cancel',
        '/org/$agencyOrgId/supplier-payments/$_paymentId/cancel',
        '$base/cancel',
      ]);
      final allocation = writes[0].body! as Map<String, Object?>;
      expect(allocation['target'], 'deposit');
      expect(allocation['share_amount'], 1500);
      expect(allocation['wear_basis_points'], 2000);
      expect(allocation['basis_note'], 'Vétusté');
      expect(allocation['idempotency_key'], isNotEmpty);
      final payment = writes[1].body! as Map<String, Object?>;
      expect(payment['amount'], 3000);
      expect(payment['own_funds_advance'], isTrue);
      expect(payment['paid_on'], '2026-12-21');
      expect(payment['idempotency_key'], isNotEmpty);
    });

    test('règlement refusé (2FA) : message du serveur conservé', () async {
      final (_, server, _, work) = await _open();
      server
          .script['POST /interventions/$interventionId/invoices/$_invoiceId/payments'] = [
        problem(
          403,
          'two_factor_required',
          'Authentification à deux facteurs requise.',
        ),
      ];
      final result = await work.pay(
        _invoiceId,
        PaymentCommand(
          amount: 100,
          method: PaymentMethod.cash,
          paidOn: DateTime(2026, 12, 21),
        ),
      );
      expect(result, isA<WriteRefused>());
      expect(
        (result as WriteRefused).message,
        'Authentification à deux facteurs requise.',
      );
    });

    test('même règlement renvoyé après échec réseau : même clé', () async {
      final (api, server, _, work) = await _open();
      server.script['POST /interventions/$interventionId/invoices/$_invoiceId/payments'] =
          [networkFailure()];
      final command = PaymentCommand(
        amount: 100,
        method: PaymentMethod.cash,
        paidOn: DateTime(2026, 12, 21),
      );
      await work.pay(_invoiceId, command);
      await work.pay(_invoiceId, command);
      final keys = _writes(api).map((c) => (c.body! as Map)['idempotency_key']);
      expect(keys.toSet(), hasLength(1));
    });
  });

  group('pièces', () {
    test('dépôt : multipart avec type, visibilité en 1/0 et fichier', () async {
      final (api, server, _, work) = await _open();
      final file =
          ((apiObject('agency/intervention_invoiced')['data']!
                      as Map<String, Object?>)['files']!
                  as List<Object?>)
              .first;
      server.script['POST /interventions/$interventionId/files'] = [
        {'data': file},
      ];
      final result = await work.upload(
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2d]),
        fileName: 'devis.pdf',
        mimeType: 'application/pdf',
        kind: UploadKind.quote,
      );
      expect(result.error, isNull);
      expect(result.file!.id, _fileId);
      final post = _writes(api).single;
      expect(post.path, '$interventionPath/files');
      final form = post.body! as FormData;
      expect(Map.fromEntries(form.fields), {
        'kind': 'quote',
        'visible_to_owner': '0',
      });
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'devis.pdf');
      expect(form.files.single.value.contentType.toString(), 'application/pdf');
    });

    test('dépôt refusé : message du serveur, aucune pièce', () async {
      final (_, server, _, work) = await _open();
      server.script['POST /interventions/$interventionId/files'] = [
        problem(422, 'file_too_large', 'Fichier trop volumineux.'),
      ];
      final result = await work.upload(
        bytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'photo.png',
        mimeType: 'image/png',
        kind: UploadKind.photoBefore,
      );
      expect(result.file, isNull);
      expect(result.error, 'Fichier trop volumineux.');
    });

    test('visibilité propriétaire : PATCH du fichier', () async {
      final (api, server, _, work) = await _open();
      final file =
          ((apiObject('agency/intervention_invoiced')['data']!
                      as Map<String, Object?>)['files']!
                  as List<Object?>)
              .first;
      server.script['PATCH /interventions/$interventionId/files/$_fileId'] = [
        {'data': file},
      ];
      await work.shareFile(_fileId, toOwner: true);
      final patch = api.calls.singleWhere((c) => c.method == 'PATCH');
      expect(patch.path, '$interventionPath/files/$_fileId');
      expect(patch.body, {'visible_to_owner': true});
    });
  });
}

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_enums.dart';
import 'package:eguardimmo/features/agency/leases/services/lease_follow_up_service.dart';
import 'package:eguardimmo/features/agency/leases/services/leases_service.dart';
import 'package:eguardimmo/features/agency/leases/viewmodels/lease_viewmodel.dart';
import 'package:eguardimmo/features/agency/leases/viewmodels/leases_list_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart' show apiEmptyPage;

typedef _Setup = ({FakeApiClient client, LeasesApi server});

_Setup _setup() {
  final server = LeasesApi();
  return (client: FakeApiClient(server.call), server: server);
}

LeaseViewModel _lease(_Setup setup) => LeaseViewModel(
  LeasesService(setup.client),
  LeaseFollowUpService(setup.client),
  agencyOrgId,
  leaseId,
);

Map<String, Object?> _body(RecordedCall call) =>
    call.body! as Map<String, Object?>;

void main() {
  group('liste des baux', () {
    test(
      'la première page filtre côté serveur et les suivantes sont lues',
      () async {
        final (:client, server: _) = _setup();
        final list = LeasesListViewModel(LeasesService(client), agencyOrgId);
        await list.load();
        await pumpEventQueue();
        final leases = list.state.dataOrNull!;
        expect(leases.map((l) => l.reference), [
          'BAIL-2026-0001',
          'BAIL-2026-0002',
          'BAIL-2025-0014',
          'BAIL-2023-0003',
          'BAIL-2022-0009',
        ]);
        expect(list.hasMore, isFalse);
        expect(client.calls.first.query?['cursor'], isNull);
        expect(client.calls.last.query?['cursor'], 'eyJpZCI6ImEzIn0');
      },
    );

    test(
      'onglets et régime filtrent en local ; seule l’archive part au serveur',
      () async {
        final (:client, :server) = _setup();
        server.page = apiFixture('agency/leases/list_page');
        server.pageNext = apiEmptyPage();
        final list = LeasesListViewModel(LeasesService(client), agencyOrgId);
        await list.load();
        await pumpEventQueue();
        final reads = client.calls.length;
        expect(list.count(LeaseStatusTab.all), 6);
        expect(list.count(LeaseStatusTab.running), 3);
        list.selectTab(LeaseStatusTab.notice);
        expect(list.visible.map((l) => l.reference), ['BAIL-2026-0011']);
        list.selectTab(LeaseStatusTab.running);
        await list.applyFilters(
          regime: LeaseRegimeFilter.furnished,
          archived: false,
        );
        expect(list.visible.map((l) => l.reference), ['BAIL-2026-0002']);
        expect(list.filtersActive, isTrue);
        expect(client.calls, hasLength(reads));
        await list.applyFilters(regime: LeaseRegimeFilter.all, archived: true);
        await pumpEventQueue();
        expect(client.calls.last.query?['archived'], 1);
        expect(client.calls.last.query?.containsKey('phase'), isFalse);
        await list.resetFilters();
        await pumpEventQueue();
        expect(list.archived, isFalse);
        expect(list.filtersActive, isFalse);
      },
    );

    test('la recherche se fait en local, sans accent ni casse', () async {
      final (:client, :server) = _setup();
      server.page = apiFixture('agency/leases/list_page');
      server.pageNext = apiEmptyPage();
      final list = LeasesListViewModel(LeasesService(client), agencyOrgId);
      await list.load();
      await pumpEventQueue();
      final reads = client.calls.length;
      list.search('  2026-0011 ');
      expect(list.query, '2026-0011');
      expect(list.visible.map((l) => l.reference), ['BAIL-2026-0011']);
      list.search('zzz');
      expect(list.visible, isEmpty);
      expect(client.calls, hasLength(reads));
    });

    test(
      'un échec de page suivante se signale sans perdre la première',
      () async {
        final (:client, :server) = _setup();
        server.script['GET /leases'] = [
          server.page,
          LeasesApi.refusal('problem_forbidden', status: 403),
        ];
        final list = LeasesListViewModel(LeasesService(client), agencyOrgId);
        await list.load();
        await pumpEventQueue();
        expect(list.state.dataOrNull, hasLength(4));
        expect(list.moreError, isNotNull);
        expect(list.hasMore, isTrue);
        await list.retryMore();
        await pumpEventQueue();
        expect(list.state.dataOrNull, hasLength(5));
        expect(list.moreError, isNull);
      },
    );
  });

  group('fiche : lecture', () {
    test(
      'la fiche et l’historique des composantes sont lus ensemble',
      () async {
        final setup = _setup();
        final viewModel = _lease(setup);
        await viewModel.load();
        final view = viewModel.state.dataOrNull!;
        expect(view.lease.reference, 'BAIL-2026-0001');
        expect(view.history, hasLength(4));
        expect(setup.server.writes, isEmpty);
      },
    );
  });

  group('fiche : écritures', () {
    test('signer envoie lock_version et date, puis relit la fiche', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      final reads = setup.server.reads.length;
      final result = await viewModel.sign(DateTime(2026, 11, 10));
      expect(result, isA<WriteDone>());
      final call = setup.server.writes.single;
      expect(call.path, '${setup.server.leasePath}/sign');
      expect(_body(call), {'lock_version': 4, 'signed_on': '2026-11-10'});
      expect(setup.server.reads.length, greaterThan(reads));
    });

    test('un 409 de version périmée est expliqué et la fiche relue', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      setup.server.script['POST /leases/$leaseId/cancel'] = [
        LeasesApi.refusal('problem_stale', status: 409),
      ];
      final reads = setup.server.reads.length;
      final result = await viewModel.cancel();
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).status, 409);
      expect(result.message, contains('modifié'));
      expect(setup.server.reads.length, greaterThan(reads));
    });

    test('un double appui n’envoie qu’une seule écriture', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      final first = viewModel.terminate(
        amicable: true,
        endsOn: DateTime(2027, 2, 1),
        reason: 'Accord des parties',
        requestedBy: NoticeGivenBy.tenant,
      );
      final second = viewModel.terminate(
        amicable: true,
        endsOn: DateTime(2027, 2, 1),
        reason: 'Accord des parties',
        requestedBy: NoticeGivenBy.tenant,
      );
      expect(await second, isA<WriteIgnored>());
      expect(await first, isA<WriteDone>());
      expect(setup.server.writes, hasLength(1));
      expect(_body(setup.server.writes.single), {
        'lock_version': 4,
        'ends_on': '2027-02-01',
        'amicable': true,
        'termination_reason': 'Accord des parties',
        'requested_by': 'tenant',
      });
    });

    test('réviser envoie les montants mineurs par composante', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      await viewModel.revise(
        reason: TermReason.revision,
        effectiveOn: DateTime(2027, 7),
        changes: const [TermChange(componentTermId: rentTermId, amount: 87500)],
      );
      final call = setup.server.writes.single;
      expect(call.path, '${setup.server.leasePath}/terms/revise');
      expect(_body(call), {
        'lock_version': 4,
        'effective_on': '2027-07-01',
        'reason': 'revision',
        'changes': [
          {'component_term_id': rentTermId, 'amount': 87500, 'close': false},
        ],
      });
    });

    test('une révision trop tôt est expliquée en français', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      setup.server.script['POST /leases/$leaseId/terms/revise'] = [
        LeasesApi.refusal('problem_too_early', status: 409),
      ];
      final result = await viewModel.revise(
        reason: TermReason.revision,
        effectiveOn: DateTime(2026, 12),
        changes: const [TermChange(componentTermId: rentTermId, amount: 90000)],
      );
      expect((result as WriteRefused).message, contains('un an'));
    });

    test(
      'archiver n’envoie pas de lock_version, restaurer supprime l’archivage',
      () async {
        final setup = _setup();
        final viewModel = _lease(setup);
        await viewModel.load();
        await viewModel.archive();
        await viewModel.restore();
        expect(
          setup.server.writes.first.path,
          '${setup.server.leasePath}/archive',
        );
        expect(setup.server.writes.first.body, isNull);
        expect(setup.server.writes.last.method, 'DELETE');
        expect(
          setup.server.writes.last.path,
          '${setup.server.leasePath}/archive',
        );
      },
    );

    test('dupliquer lit l’identifiant du nouveau brouillon', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      final result = await viewModel.duplicate(DateTime(2027, 2));
      expect(result, isA<WriteDone>());
      expect(viewModel.createdId, createdLeaseId);
      expect(_body(setup.server.writes.single), {'starts_on': '2027-02-01'});
    });

    test('ajouter une partie joint la lock_version, terminer un lot désigne le remplaçant', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      await viewModel.addParty({
        'party_id': '01a1ef81-c500-7000-8000-0000000000e9',
        'role': 'occupant',
        'joint_liability': false,
      });
      await viewModel.endUnit(
        unitLineId,
        validTo: DateTime(2027, 3, 1),
        replaceWithUnitId: unitId,
      );
      expect(_body(setup.server.writes.first)['lock_version'], 4);
      expect(
        setup.server.writes.first.path,
        '${setup.server.leasePath}/parties',
      );
      expect(_body(setup.server.writes.last), {
        'lock_version': 4,
        'valid_to': '2027-03-01',
        'replace_with_unit_id': unitId,
      });
    });

    test(
      'un préavis relié à une demande de congé porte son identifiant',
      () async {
        final setup = _setup();
        final viewModel = _lease(setup);
        await viewModel.load();
        await viewModel.recordNotice(
          givenBy: NoticeGivenBy.tenant,
          receivedOn: DateTime(2026, 11, 10),
          reason: 'Mutation professionnelle',
          replace: false,
          noticeRequestId: noticeRequestId,
        );
        expect(_body(setup.server.writes.single), {
          'lock_version': 4,
          'notice_given_by': 'tenant',
          'notice_received_on': '2026-11-10',
          'notice_departure_on': null,
          'termination_reason': 'Mutation professionnelle',
          'replace': false,
          'notice_request_id': noticeRequestId,
        });
      },
    );

    test('renouveler envoie durée et montants révisés', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      await viewModel.renew(
        durationMonths: 36,
        changes: const [TermChange(componentTermId: rentTermId, amount: 90000)],
      );
      final call = setup.server.writes.single;
      expect(call.path, '${setup.server.leasePath}/renew');
      expect(_body(call)['duration_months'], 36);
      expect(_body(call)['lock_version'], 4);
    });

    test('un avenant joint la pièce de type avenant au bail', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      await viewModel.revise(
        reason: TermReason.amendment,
        effectiveOn: DateTime(2026, 12),
        changes: const [TermChange(componentTermId: rentTermId, amount: 90000)],
        amendmentFile: pngHeader(),
      );
      final paths = setup.server.writes.map((c) => c.path).toList();
      expect(paths, [
        '${setup.server.leasePath}/terms/revise',
        '${setup.server.base}/documents/files',
        '${setup.server.leasePath}/documents',
      ]);
      expect(_body(setup.server.writes.first)['reason'], 'amendment');
      expect(_body(setup.server.writes.last)['kind'], 'amendment');
    });

    test('signer avec un fichier téléverse d’abord la pièce du bail', () async {
      final setup = _setup();
      final viewModel = _lease(setup);
      await viewModel.load();
      await viewModel.sign(DateTime(2026, 11, 10), file: pngHeader());
      final upload = setup.server.writes.first;
      expect(upload.path, '${setup.server.base}/documents/files');
      final form = upload.body! as FormData;
      expect(
        {for (final field in form.fields) field.key: field.value},
        {
          'subject_type': 'lease',
          'subject_id': leaseId,
          'category': 'supporting',
        },
      );
      expect(form.files.single.key, 'file');
      expect(_body(setup.server.writes.last)['signed_file_id'], isNotNull);
    });

    test(
      'un fichier qui n’est pas une image est refusé avant tout envoi',
      () async {
        final setup = _setup();
        final viewModel = _lease(setup);
        await viewModel.load();
        final result = await viewModel.sign(
          DateTime(2026, 11, 10),
          file: pngHeader().sublist(0, 4),
        );
        expect(result, isA<WriteRefused>());
        expect(setup.server.writes, isEmpty);
      },
    );
  });
}

import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_commands.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_remark.dart';
import 'package:eguardimmo/features/agency/inspections/services/agency_inspections_service.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspection_composer_viewmodel.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspection_detail_viewmodel.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspections_viewmodel.dart';
import 'package:eguardimmo/features/agency/services/agency_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'inspections_api.dart';

final _meta = InspectionMeta(
  kind: InspectionKind.exit,
  performedOn: DateTime(2026, 11, 10),
  performer: InspectionPerformer.agent,
  exitMatchesEntry: true,
  signatories: const [],
);

InspectionDetailViewModel _detail(InspectionsApi server, FakeApiClient api) =>
    InspectionDetailViewModel(
      AgencyInspectionsService(api),
      agencyOrgId,
      exitId,
    );

void main() {
  test('la liste charge les lignes du bail demandé', () async {
    final server = InspectionsApi();
    final api = FakeApiClient(server.call);
    final viewModel = InspectionsViewModel(
      AgencyInspectionsService(api),
      agencyOrgId,
      leaseId: leaseId,
    );
    await viewModel.load();
    expect(viewModel.state, isA<Loaded<Object?>>());
    expect(viewModel.state.dataOrNull, hasLength(3));
    expect(api.calls.single.query?['lease'], leaseId);
  });

  test('une panne de liste est un échec, pas une liste vide', () async {
    final api = FakeApiClient((_) => networkFailure());
    final viewModel = InspectionsViewModel(
      AgencyInspectionsService(api),
      agencyOrgId,
    );
    await viewModel.load();
    expect(viewModel.state, isA<Failed<Object?>>());
  });

  group('fiche', () {
    test(
      'assemble la ressource, son contexte, la contrepartie et les remarques',
      () async {
        final server = InspectionsApi();
        final viewModel = _detail(server, FakeApiClient(server.call));
        await viewModel.load();
        final detail = viewModel.state.dataOrNull!;
        expect(detail.inspection.id, exitId);
        expect(detail.context?.leaseReference, 'BL-2026-87122');
        expect(detail.counterpart?.id, entryId);
        expect(detail.remarks, isEmpty);
      },
    );

    test('publier relit la fiche et renvoie WriteDone', () async {
      final server = InspectionsApi();
      final api = FakeApiClient(server.call);
      final viewModel = _detail(server, api);
      await viewModel.load();
      final result = await viewModel.publish();
      expect(result, isA<WriteDone>());
      expect(
        api.calls.where((c) => c.method == 'POST').single.path,
        '/org/$agencyOrgId/inspections/$exitId/publish',
      );
      expect(viewModel.state.dataOrNull!.inspection.isPublished, isTrue);
    });

    test('un 409 de version périmée relit la fiche et l’affiche', () async {
      final server = InspectionsApi();
      final api = FakeApiClient(server.call);
      final viewModel = _detail(server, api);
      await viewModel.load();
      server.script['PATCH /inspections/$exitId'] = [
        apiProblem(
          'agency/inspections/problem_inspection_stale_version',
          status: 409,
        ),
      ];
      final before = api.calls.length;
      final result = await viewModel.update(_meta);
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).status, 409);
      expect(api.calls.skip(before).any((c) => c.method == 'GET'), isTrue);
    });

    test('un 422 est refusé sans relire la fiche', () async {
      final server = InspectionsApi();
      final api = FakeApiClient(server.call);
      final viewModel = _detail(server, api);
      await viewModel.load();
      server.script['PATCH /inspections/$exitId'] = [
        apiProblem('agency/inspections/problem_validation_failed', status: 422),
      ];
      final before = api.calls.length;
      final result = await viewModel.update(_meta) as WriteRefused;
      expect(result.status, 422);
      expect(result.fieldErrors.keys, contains('performed_on'));
      expect(api.calls.skip(before).where((c) => c.method == 'GET'), isEmpty);
    });

    test('répondre à une remarque relit les remarques', () async {
      final server = InspectionsApi();
      final api = FakeApiClient(server.call);
      final viewModel = InspectionDetailViewModel(
        AgencyInspectionsService(api),
        agencyOrgId,
        entryId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.openRemarks, 1);
      final result = await viewModel.answer(
        remarkId,
        const RemarkAnswerCommand(
          answer: RemarkAnswer.accepted,
          body: 'Ajoutée au dossier.',
        ),
      );
      expect(result, isA<WriteDone>());
      expect(viewModel.state.dataOrNull!.openRemarks, 0);
    });

    test('sans fiche chargée, une écriture est ignorée', () async {
      final server = InspectionsApi();
      final viewModel = _detail(server, FakeApiClient(server.call));
      expect(await viewModel.publish(), isA<WriteIgnored>());
    });
  });

  group('création', () {
    InspectionComposerViewModel build(
      InspectionsApi server,
      FakeApiClient api,
    ) => InspectionComposerViewModel(
      AgencyInspectionsService(api),
      AgencyService(api),
      agencyOrgId,
    );

    final pdf = InspectionPdf(bytes: pdfBytes, name: 'sortie.pdf');

    test('propose les baux hors brouillons', () async {
      final server = InspectionsApi();
      final viewModel = build(server, FakeApiClient(server.call));
      await viewModel.load();
      expect(viewModel.state.dataOrNull, isNotEmpty);
    });

    test('record mémorise la ressource créée', () async {
      final server = InspectionsApi();
      final viewModel = build(server, FakeApiClient(server.call));
      await viewModel.load();
      final result = await viewModel.record(leaseId, _meta, pdf);
      expect(result, isA<WriteDone>());
      expect(viewModel.created?.id, exitId);
    });

    test('un renvoi après une coupure garde le même client_id', () async {
      final server = InspectionsApi();
      final api = FakeApiClient(server.call);
      final viewModel = build(server, api);
      await viewModel.load();
      server.script['POST /leases/$leaseId/inspections'] = [networkFailure()];
      final first = await viewModel.record(leaseId, _meta, pdf);
      expect(first, isA<WriteRefused>());
      await viewModel.record(leaseId, _meta, pdf);
      final ids = [
        for (final call in api.calls.where((c) => c.method == 'POST'))
          firstFormField(call, 'client_id'),
      ];
      expect(ids, hasLength(2));
      expect(ids.first, ids.last);
    });

    test('une demande différente reçoit un nouveau client_id', () async {
      final server = InspectionsApi();
      final api = FakeApiClient(server.call);
      final viewModel = build(server, api);
      await viewModel.load();
      server.script['POST /leases/$leaseId/inspections'] = [networkFailure()];
      await viewModel.record(leaseId, _meta, pdf);
      await viewModel.record(
        leaseId,
        InspectionMeta(
          kind: InspectionKind.exit,
          performedOn: DateTime(2026, 11, 11),
          performer: InspectionPerformer.agent,
          exitMatchesEntry: true,
          signatories: const [],
        ),
        pdf,
      );
      final ids = {
        for (final call in api.calls.where((c) => c.method == 'POST'))
          firstFormField(call, 'client_id'),
      };
      expect(ids, hasLength(2));
    });

    test('un 422 est restitué avec ses erreurs de champ', () async {
      final server = InspectionsApi();
      final viewModel = build(server, FakeApiClient(server.call));
      await viewModel.load();
      server.script['POST /leases/$leaseId/inspections'] = [
        apiProblem('agency/inspections/problem_validation_failed', status: 422),
      ];
      final result =
          await viewModel.record(leaseId, _meta, pdf) as WriteRefused;
      expect(result.fieldErrors['performed_on'], isNotEmpty);
      expect(viewModel.created, isNull);
    });
  });
}

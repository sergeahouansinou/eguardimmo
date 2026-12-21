import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_commands.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_remark.dart';
import 'package:eguardimmo/features/agency/inspections/services/agency_inspections_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'inspections_api.dart';

final _meta = InspectionMeta(
  kind: InspectionKind.exit,
  performedOn: DateTime(2026, 11, 10),
  performer: InspectionPerformer.agent,
  exitMatchesEntry: false,
  signatories: [
    Signatory(
      name: 'Agent Immo',
      capacity: 'Mandataire',
      date: DateTime(2026, 11, 10),
    ),
  ],
);

final _pdf = InspectionPdf(bytes: pdfBytes, name: 'sortie.pdf');

(AgencyInspectionsService, FakeApiClient, InspectionsApi) _rig() {
  final server = InspectionsApi();
  final api = FakeApiClient(server.call);
  return (AgencyInspectionsService(api), api, server);
}

void main() {
  test(
    'rows demande des pages de 100 triées par date et filtre par bail',
    () async {
      final (service, api, _) = _rig();
      final rows = await service.rows(agencyOrgId, leaseId: leaseId);
      expect(rows, hasLength(3));
      final call = api.calls.single;
      expect(call.path, '/org/$agencyOrgId/reporting/inspections');
      expect(call.query, {
        'page': 1,
        'per_page': 100,
        'sort': 'date',
        'direction': 'desc',
        'lease': leaseId,
      });
    },
  );

  test('rows suit les pages jusqu’à la dernière', () async {
    final (service, api, server) = _rig();
    final page = Map<String, Object?>.from(server.rows! as Map);
    page['meta'] = {...(page['meta']! as Map<String, Object?>), 'last_page': 2};
    server.rows = page;
    await service.rows(agencyOrgId);
    expect(api.calls.map((c) => c.query?['page']), [1, 2]);
  });

  test('rows refuse une liste trop longue plutôt que de la tronquer', () async {
    final (service, _, server) = _rig();
    final page = Map<String, Object?>.from(server.rows! as Map);
    page['meta'] = {
      ...(page['meta']! as Map<String, Object?>),
      'last_page': 50,
    };
    server.rows = page;
    await expectLater(service.rows(agencyOrgId), throwsA(isA<Exception>()));
  });

  test('inspection et remarques lisent les routes de la fiche', () async {
    final (service, api, _) = _rig();
    final inspection = await service.inspection(agencyOrgId, entryId);
    final remarks = await service.remarks(agencyOrgId, entryId);
    expect(inspection.kind, InspectionKind.entry);
    expect(remarks.single.isOpen, isTrue);
    expect(api.calls.map((c) => c.path), [
      '/org/$agencyOrgId/inspections/$entryId',
      '/org/$agencyOrgId/inspections/$entryId/remarks',
    ]);
  });

  test(
    'record envoie le PDF, les champs et les signataires en multipart',
    () async {
      final (service, api, _) = _rig();
      final created = await service.record(
        agencyOrgId,
        leaseId,
        _meta,
        _pdf,
        clientId: 'a1b2c3d4-0000-4000-8000-000000000001',
      );
      expect(created.id, exitId);
      final call = api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '/org/$agencyOrgId/leases/$leaseId/inspections');
      final fields = {for (final f in formFields(call)) f.key: f.value};
      expect(fields, {
        'kind': 'exit',
        'performed_on': '2026-11-10',
        'performed_by': 'agent',
        'exit_matches_entry': '0',
        'client_id': 'a1b2c3d4-0000-4000-8000-000000000001',
        'signatories[0][name]': 'Agent Immo',
        'signatories[0][capacity]': 'Mandataire',
        'signatories[0][date]': '2026-11-10',
      });
    },
  );

  test('record n’envoie pas la conformité pour une entrée', () async {
    final (service, api, _) = _rig();
    await service.record(
      agencyOrgId,
      leaseId,
      InspectionMeta(
        kind: InspectionKind.entry,
        performedOn: DateTime(2026, 11, 10),
        performer: InspectionPerformer.parties,
        signatories: const [],
      ),
      _pdf,
      clientId: 'a1b2c3d4-0000-4000-8000-000000000002',
    );
    expect(firstFormField(api.calls.single, 'exit_matches_entry'), isNull);
  });

  test(
    'update porte lock_version et seulement les champs modifiables',
    () async {
      final (service, api, _) = _rig();
      await service.update(agencyOrgId, exitId, _meta, lockVersion: 4);
      final call = api.calls.single;
      expect(call.method, 'PATCH');
      expect(call.body, {
        'lock_version': 4,
        'performed_on': '2026-11-10',
        'performed_by': 'agent',
        'signatories': [
          {
            'name': 'Agent Immo',
            'capacity': 'Mandataire',
            'date': '2026-11-10',
          },
        ],
        'exit_matches_entry': false,
      });
    },
  );

  test('publish et réponse de remarque appellent leurs routes', () async {
    final (service, api, _) = _rig();
    await service.publish(agencyOrgId, exitId);
    await service.answerRemark(
      agencyOrgId,
      remarkId,
      const RemarkAnswerCommand(
        answer: RemarkAnswer.noted,
        body: 'Pris en note.',
      ),
    );
    expect(
      api.calls.first.path,
      '/org/$agencyOrgId/inspections/$exitId/publish',
    );
    expect(
      api.calls.last.path,
      '/org/$agencyOrgId/inspection-remarks/$remarkId/answer',
    );
    expect(api.calls.last.body, {'answer': 'noted', 'body': 'Pris en note.'});
  });

  test('document télécharge le PDF', () async {
    final (service, _, _) = _rig();
    final file = await service.document(agencyOrgId, entryId);
    expect(file.bytes, pdfBytes);
    expect(file.contentType, 'application/pdf');
  });

  test('un 409 du serveur remonte tel quel', () async {
    final (service, _, server) = _rig();
    server.script['POST /inspections/$exitId/publish'] = [
      apiProblem(
        'agency/inspections/problem_inspection_not_publishable',
        status: 409,
      ),
    ];
    await expectLater(
      service.publish(agencyOrgId, exitId),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          'inspection_not_publishable',
        ),
      ),
    );
  });
}

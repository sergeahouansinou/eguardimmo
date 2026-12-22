import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/utils/cursor_pages.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_catalog.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_commands.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_element.dart';
import 'package:eguardimmo/features/agency/inspections/models/inspection_remark.dart';
import 'package:eguardimmo/features/agency/inspections/services/agency_inspections_service.dart';
import 'package:eguardimmo/features/agency/inspections/services/inspection_lookup_service.dart';
import 'package:eguardimmo/features/agency/inspections/services/inspection_photo_cache.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import 'inspections_api.dart';

final _org = agencyOrgId;

void main() {
  late InspectionsApi server;
  late FakeApiClient api;
  late AgencyInspectionsService service;
  late InspectionPhotoCache cache;

  setUp(() {
    server = InspectionsApi();
    api = FakeApiClient(server.call);
    cache = InspectionPhotoCache();
    service = AgencyInspectionsService(api, photoCache: cache);
  });

  List<RecordedCall> writes() => api.calls
      .where((c) => c.method != 'GET' && c.method != 'DOWNLOAD')
      .toList();

  group('lectures', () {
    test('rows : tri, filtre de sens et de bail dans la requête', () async {
      final rows = await service.rows(
        _org,
        kind: InspectionKind.exit,
        leaseId: inspectionLeaseId,
      );
      expect(rows, hasLength(2));
      final call = api.calls.single;
      expect(call.path, '/org/$_org/reporting/inspections');
      expect(call.query, {
        'page': 1,
        'per_page': 100,
        'sort': 'date',
        'direction': 'desc',
        'lease': inspectionLeaseId,
        'kind': 'exit',
      });
    });

    test('rows : suit les pages jusqu’à la dernière', () async {
      final first = insFixture('reporting_inspections');
      server.script['GET /reporting/inspections'] = [
        {
          ...first,
          'meta': {...first['meta']! as Map<String, Object?>, 'last_page': 2},
        },
        insFixture('reporting_inspections_none'),
      ];
      final rows = await service.rows(_org);
      expect(rows, hasLength(3));
      expect(api.calls.map((c) => c.query!['page']), [1, 2]);
    });

    test(
      'rows : liste jamais terminée, erreur plutôt qu’une liste tronquée',
      () async {
        final first = insFixture('reporting_inspections');
        server.script['GET /reporting/inspections'] = [
          for (var i = 0; i < AgencyInspectionsService.maxPages; i++)
            {
              ...first,
              'meta': {
                ...first['meta']! as Map<String, Object?>,
                'last_page': 99,
              },
            },
        ];
        await expectLater(
          service.rows(_org),
          throwsA(isA<ListTruncatedException>()),
        );
      },
    );

    test('inspection : fiche avec éléments', () async {
      server.entry = 'inspection_in_progress';
      final inspection = await service.inspection(_org, entryId);
      expect(inspection.elements, hasLength(6));
    });

    test(
      'inspection : identifiant qui n’est pas un UUID refusé avant l’appel',
      () async {
        await expectLater(
          service.inspection(_org, '../etc'),
          throwsA(isA<Object>()),
        );
        expect(api.calls, isEmpty);
      },
    );

    test('document : PDF borné, type PDF exigé', () async {
      final file = await service.document(_org, entryId);
      expect(file.bytes, pdfBytes);
      final call = api.calls.single;
      expect(call.method, 'DOWNLOAD');
      expect(call.body, {'application/pdf'});
    });

    test('remarks : pagination par curseur', () async {
      final remarks = await service.remarks(_org, entryId);
      expect(remarks.single.id, remarkId);
      expect(api.calls.single.query!['per_page'], isNotNull);
    });
  });

  group('écritures', () {
    test(
      'createDraft : corps JSON sans champ vide, clé d’idempotence',
      () async {
        final created = await service.createDraft(
          _org,
          InspectionDraft(
            leaseId: inspectionLeaseId,
            kind: InspectionKind.exit,
            performedOn: DateTime(2026, 12, 21),
            performer: InspectionPerformer.bailiff,
            exitMatchesEntry: false,
            notes: '  Clés rendues  ',
          ),
          clientId: 'cle-1',
        );
        expect(created.reference, isNotEmpty);
        final call = writes().single;
        expect(call.path, '/org/$_org/leases/$inspectionLeaseId/inspections');
        expect(call.body, {
          'kind': 'exit',
          'performed_on': '2026-12-21',
          'performed_by': 'bailiff',
          'exit_matches_entry': false,
          'notes': 'Clés rendues',
          'client_id': 'cle-1',
        });
      },
    );

    test('createDraft : notes vides et conformité inconnue omises', () async {
      await service.createDraft(
        _org,
        InspectionDraft(
          leaseId: inspectionLeaseId,
          kind: InspectionKind.entry,
          performedOn: DateTime(2026, 12, 21),
          performer: InspectionPerformer.agent,
        ),
        clientId: 'cle-2',
      );
      final body = writes().single.body! as Map<String, Object?>;
      expect(body.containsKey('notes'), isFalse);
      expect(body.containsKey('exit_matches_entry'), isFalse);
    });

    test(
      'addElement : multipart, virgule du relevé en point, photos en cache',
      () async {
        final element = await service.addElement(
          _org,
          entryId,
          ElementDraft(
            zone: 'Salon',
            type: 'Murs',
            condition: ElementCondition.fresh,
            comment: ' Peinture refaite ',
            meterReading: '12,5',
            photos: [
              ElementPhotoUpload(
                bytes: Uint8List.fromList([1, 2]),
                name: 'a.jpg',
              ),
              ElementPhotoUpload(bytes: Uint8List.fromList([3]), name: 'b.jpg'),
            ],
          ),
          clientId: 'cle-3',
        );
        final call = writes().single;
        expect(call.path, '/org/$_org/inspections/$entryId/elements');
        expect(firstFormField(call, 'condition'), 'new');
        expect(firstFormField(call, 'comment'), 'Peinture refaite');
        expect(firstFormField(call, 'meter_reading'), '12.5');
        expect(firstFormField(call, 'client_id'), 'cle-3');
        expect(formFiles(call).map((f) => f.key), ['photos[0]', 'photos[1]']);
        expect(
          cache.get(_org, element.photos[0].id),
          Uint8List.fromList([1, 2]),
        );
        expect(cache.get(_org, element.photos[1].id), Uint8List.fromList([3]));
      },
    );

    test('close : champs, signataires, client et pièce d’identité', () async {
      await service.close(
        _org,
        entryId,
        CloseCommand(
          lockVersion: 4,
          pdf: InspectionPdf(bytes: pdfBytes, name: 'INS-000001.pdf'),
          signatories: [
            Signatory(
              name: 'Agent',
              capacity: 'Agent',
              date: DateTime(2026, 12, 21),
              outcome: SignatoryOutcome.signed,
            ),
            Signatory(
              name: 'Client',
              capacity: 'Locataire',
              date: DateTime(2026, 12, 21),
              outcome: SignatoryOutcome.refused,
              refusalReason: 'Désaccord',
            ),
          ],
          client: const InspectionClient(
            firstName: 'Awa',
            lastName: 'Diallo',
            email: 'awa@example.test',
          ),
          identityPhoto: ElementPhotoUpload(
            bytes: Uint8List(2),
            name: 'id.jpg',
          ),
        ),
      );
      final call = writes().single;
      expect(call.path, '/org/$_org/inspections/$entryId/close');
      final fields = {for (final f in formFields(call)) f.key: f.value};
      expect(fields['lock_version'], '4');
      expect(fields['signatories[0][outcome]'], 'signed');
      expect(fields.containsKey('signatories[0][refusal_reason]'), isFalse);
      expect(fields['signatories[1][outcome]'], 'refused');
      expect(fields['signatories[1][refusal_reason]'], 'Désaccord');
      expect(fields['client[email]'], 'awa@example.test');
      expect(formFiles(call).map((f) => f.key), ['file', 'identity_photo']);
    });

    test('publish, send et answerRemark : chemins et corps', () async {
      await service.publish(_org, entryId);
      await service.send(_org, entryId, 'a@b.fr');
      await service.answerRemark(
        _org,
        remarkId,
        const RemarkAnswerCommand(answer: RemarkAnswer.refused, body: 'Non'),
      );
      final calls = writes();
      expect(calls[0].path, '/org/$_org/inspections/$entryId/publish');
      expect(calls[1].body, {'email': 'a@b.fr'});
      expect(calls[2].path, '/org/$_org/inspection-remarks/$remarkId/answer');
      expect(calls[2].body, {'answer': 'refused', 'body': 'Non'});
    });

    test('refus du serveur : l’exception remonte telle quelle', () async {
      server.script['POST /inspections/$entryId/publish'] = [
        problem(409, 'inspection_not_publishable', 'Publication impossible.'),
      ];
      await expectLater(
        service.publish(_org, entryId),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 409)),
      );
    });
  });

  group('photos', () {
    test(
      'elementPhoto : téléchargée une fois puis servie depuis la mémoire',
      () async {
        const photoId = '01a29dd0-241b-7033-8c2f-f2b3db9fb957';
        final first = await service.elementPhoto(_org, photoId);
        final second = await service.elementPhoto(_org, photoId);
        expect(second, first);
        expect(api.calls.where((c) => c.method == 'DOWNLOAD'), hasLength(1));
      },
    );

    test('cache : borné, la plus ancienne est évincée', () {
      final small = InspectionPhotoCache(maxBytes: 4)
        ..put(_org, 'a', Uint8List(3))
        ..put(_org, 'b', Uint8List(3));
      expect(small.get(_org, 'a'), isNull);
      expect(small.get(_org, 'b'), isNotNull);
      small.put(_org, 'c', Uint8List(9));
      expect(small.get(_org, 'c'), isNull);
    });

    test('cache : cloisonné par organisation', () {
      final shared = InspectionPhotoCache()..put('org-1', 'p', Uint8List(1));
      expect(shared.get('org-2', 'p'), isNull);
    });
  });

  group('InspectionLookupService', () {
    late InspectionLookupService lookup;

    setUp(() => lookup = InspectionLookupService(api));

    test('leases : adresse du bien rattachée au bail', () async {
      final leases = await lookup.leases(_org);
      expect(leases, hasLength(2));
      expect(leases.first.address?.oneLine, contains('Lyon'));
      expect(leases.first.tenantNames, ['Édouard Gillet', 'Léa Gillet']);
    });

    test(
      'leases : la panne réseau remonte telle quelle, pas en erreur groupée',
      () async {
        server.script['GET /leases'] = [networkFailure()];
        await expectLater(lookup.leases(_org), throwsA(isA<ApiException>()));
      },
    );

    test('catalogs : zones et types lus ensemble', () async {
      final catalogs = await lookup.catalogs(_org);
      expect(catalogs.zones.first.name, 'Entrée');
      expect(catalogs.types.first.name, 'Murs');
    });

    test('création, modification, suppression : chemins et corps', () async {
      await lookup.createEntry(_org, CatalogKind.zone, 'Terrasse', floor: 0);
      await lookup.createEntry(_org, CatalogKind.type, 'Rideau');
      await lookup.updateEntry(_org, CatalogKind.zone, 'z1', 'Patio', floor: 2);
      await lookup.deleteEntry(_org, CatalogKind.type, 't1');
      final calls = writes();
      expect(calls[0].body, {'name': 'Terrasse', 'floor': 0});
      expect(calls[1].body, {'name': 'Rideau'});
      expect(calls[2].path, '/org/$_org/inspection-zones/z1');
      expect(calls[3].method, 'DELETE');
      expect(calls[3].path, '/org/$_org/inspection-element-types/t1');
    });

    test('leaseStart : date de début du bail', () async {
      expect(
        await lookup.leaseStart(_org, inspectionLeaseId),
        DateTime(2026, 1, 1),
      );
    });
  });
}

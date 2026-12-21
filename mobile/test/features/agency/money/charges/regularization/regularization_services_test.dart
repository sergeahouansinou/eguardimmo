import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/exercise_input.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/services/exercises_service.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/services/keys_service.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/services/statements_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/fakes.dart';
import 'regularization_fixtures.dart';

({FakeApiClient api, ChargesApi server}) _setup([ChargesApi? server]) {
  final backend = server ?? ChargesApi();
  return (api: FakeApiClient(backend.call), server: backend);
}

RecordedCall _last(FakeApiClient api) => api.calls.last;

void main() {
  group('exercices', () {
    test('liste : filtres serveur et pagination par curseur', () async {
      final s = _setup();
      final list = await ExercisesService(s.api).list(
        agencyOrgId,
        propertyId: propertyId,
        status: ExerciseStatus.computed,
      );
      expect(list.single.id, exerciseId);
      final call = _last(s.api);
      expect(call.path, '$chargesPath/exercises');
      expect(call.query, {
        'property_id': propertyId,
        'status': 'computed',
        'per_page': 100,
      });
    });

    test('liste sans filtre : aucun paramètre vide', () async {
      final s = _setup();
      await ExercisesService(s.api).list(agencyOrgId);
      expect(_last(s.api).query, {'per_page': 100});
    });

    test('fiche et calcul', () async {
      final s = _setup();
      final service = ExercisesService(s.api);
      final detail = await service.show(agencyOrgId, exerciseId);
      expect(detail.items, hasLength(1));
      final computed = await service.compute(
        agencyOrgId,
        exerciseId,
        idempotencyKey: 'k-1',
      );
      expect(computed.excluded, hasLength(1));
      expect(_last(s.api).method, 'POST');
      expect(_last(s.api).path, '$exercisePath/compute');
      expect(_last(s.api).headers, {'Idempotency-Key': 'k-1'});
    });

    test('création : corps sans poste, fin exclue', () async {
      final s = _setup();
      final created = await ExercisesService(s.api).create(
        agencyOrgId,
        const NewExerciseInput(
          propertyId: propertyId,
          periodStart: '2025-01-01',
          periodEnd: '2026-01-01',
        ),
        idempotencyKey: 'k-2',
      );
      expect(created.exercise.id, newExerciseId);
      expect(_last(s.api).path, '$chargesPath/exercises');
      expect(_last(s.api).body, {
        'property_id': propertyId,
        'period_start': '2025-01-01',
        'period_end': '2026-01-01',
        'items': <Object?>[],
      });
      expect(_last(s.api).headers, {'Idempotency-Key': 'k-2'});
    });

    test(
      'modification : verrou de version et clé d’idempotence en PATCH',
      () async {
        final s = _setup();
        await ExercisesService(s.api).update(
          agencyOrgId,
          exerciseId,
          lockVersion: 3,
          items: [
            {'label': 'Eau'},
          ],
          idempotencyKey: 'k-3',
        );
        final call = _last(s.api);
        expect(call.method, 'PATCH');
        expect(call.path, exercisePath);
        expect(call.body, {
          'lock_version': 3,
          'items': [
            {'label': 'Eau'},
          ],
        });
        expect(call.headers, {'Idempotency-Key': 'k-3'});
      },
    );

    test(
      'émission : accusé de prescription seulement s’il est donné',
      () async {
        final s = _setup();
        final service = ExercisesService(s.api);
        await service.issue(
          agencyOrgId,
          exerciseId,
          acknowledgePrescription: false,
          idempotencyKey: 'k-4',
        );
        expect(_last(s.api).path, '$exercisePath/issue');
        expect(_last(s.api).body, <String, Object?>{});
        await service.issue(
          agencyOrgId,
          exerciseId,
          acknowledgePrescription: true,
          idempotencyKey: 'k-4',
        );
        expect(_last(s.api).body, {'acknowledge_prescription': true});
      },
    );

    test('abandon', () async {
      final s = _setup();
      final exercise = await ExercisesService(s.api)
          .discard(agencyOrgId, exerciseId, idempotencyKey: 'k-5');
      expect(exercise.status, ExerciseStatus.discarded);
      expect(_last(s.api).path, '$exercisePath/discard');
    });

    test('export CSV et dépenses sources', () async {
      final s = _setup();
      final service = ExercisesService(s.api);
      final file = await service.statementsCsv(agencyOrgId, exerciseId);
      expect(file.bytes, isNotEmpty);
      expect(_last(s.api).path, '$exercisePath/statements.csv');
      expect(_last(s.api).body, ExercisesService.csvTypes);
      final expenses = await service.sourceExpenses(agencyOrgId, propertyId);
      expect(expenses.single.id, expenseId);
      expect(_last(s.api).path, '$chargesPath/expenses');
      expect(_last(s.api).query, {
        'property_id': propertyId,
        'status': 'recorded',
        'per_page': 100,
      });
    });

    test('identifiant invalide : refus avant tout appel', () {
      final s = _setup();
      expect(
        () => ExercisesService(s.api).show(agencyOrgId, '../x'),
        throwsA(anything),
      );
      expect(s.api.calls, isEmpty);
    });
  });

  group('décomptes', () {
    test('vue d’ensemble : requête serveur complète', () async {
      final s = _setup();
      final overview = await StatementsService(s.api).overview(
        agencyOrgId,
        const StatementsQuery(
          year: 2025,
          tab: 'sent',
          query: ' Hernandez ',
          propertyId: propertyId,
          sort: 'balance',
          descending: true,
          page: 2,
        ),
      );
      expect(overview.rows, hasLength(1));
      expect(_last(s.api).path, '$chargesPath/statements/overview');
      expect(_last(s.api).query, {
        'year': 2025,
        'tab': 'sent',
        'q': 'Hernandez',
        'property': propertyId,
        'sort': 'balance',
        'direction': 'desc',
        'page': 2,
        'per_page': 50,
      });
    });

    test('fiche, PDF et reprise', () async {
      final s = _setup();
      final service = StatementsService(s.api);
      expect((await service.show(agencyOrgId, statementId)).issued, isTrue);
      final pdf = await service.pdf(agencyOrgId, statementId);
      expect(pdf.contentType, 'application/pdf');
      expect(_last(s.api).path, '$statementPath/pdf');
      await service.retry(agencyOrgId, statementId, idempotencyKey: 'k-6');
      expect(_last(s.api).path, '$statementPath/retry');
      expect(_last(s.api).headers, {'Idempotency-Key': 'k-6'});
    });

    test('rectification : motif nettoyé, nouvel exercice renvoyé', () async {
      final s = _setup();
      final exercise = await StatementsService(s.api).rectify(
        agencyOrgId,
        statementId,
        '  Facture omise ',
        idempotencyKey: 'k-7',
      );
      expect(exercise.exercise.id, newExerciseId);
      expect(_last(s.api).path, '$statementPath/rectify');
      expect(_last(s.api).body, {'reason': 'Facture omise'});
    });

    test('plan d’échelonnement et partage d’une pièce', () async {
      final s = _setup();
      final service = StatementsService(s.api);
      await service.recordPlan(
        agencyOrgId,
        statementId,
        const PlanInput(PlanBasis.agreement, ' Accord écrit '),
        idempotencyKey: 'k-8',
      );
      expect(_last(s.api).path, '$statementPath/installment-plan');
      expect(_last(s.api).body, {
        'basis': 'agreement',
        'reason': 'Accord écrit',
      });
      await service.shareFile(
        agencyOrgId,
        statementId,
        fileId,
        visible: true,
        idempotencyKey: 'k-9',
      );
      final call = _last(s.api);
      expect(call.method, 'PATCH');
      expect(call.path, '$statementPath/files/$fileId');
      expect(call.body, {'tenant_visible': true});
      expect(call.headers, {'Idempotency-Key': 'k-9'});
    });
  });

  group('clés de répartition', () {
    final base = '$chargesPath/properties/$propertyId/charge-keys';

    test('liste, création, version et archivage', () async {
      final s = _setup();
      final service = KeysService(s.api);
      final keys = await service.list(agencyOrgId, propertyId);
      expect(keys, hasLength(2));
      expect(_last(s.api).path, base);
      await service.create(
        agencyOrgId,
        propertyId,
        label: ' Eau ',
        kind: KeyKind.tantiemes,
        validFrom: '2025-01-01',
        shares: const [KeyShareInput(unitA, 600), KeyShareInput(unitB, 400)],
        idempotencyKey: 'k-10',
      );
      expect(_last(s.api).body, {
        'label': 'Eau',
        'kind': 'tantiemes',
        'valid_from': '2025-01-01',
        'shares': [
          {'unit_id': unitA, 'weight': 600},
          {'unit_id': unitB, 'weight': 400},
        ],
      });
      await service.addVersion(
        agencyOrgId,
        propertyId,
        keyId,
        validFrom: '2026-01-01',
        shares: const [],
        idempotencyKey: 'k-11',
      );
      expect(_last(s.api).path, '$base/$keyId/versions');
      expect(_last(s.api).body, {
        'valid_from': '2026-01-01',
        'shares': <Object?>[],
      });
      final archived = await service.archive(
        agencyOrgId,
        propertyId,
        keyId,
        idempotencyKey: 'k-12',
      );
      expect(archived.archived, isTrue);
      expect(_last(s.api).path, '$base/$keyId/archive');
    });
  });
}

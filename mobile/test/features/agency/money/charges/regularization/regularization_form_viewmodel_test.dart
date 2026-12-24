import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/services/exercises_service.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/services/regularization_lookup_service.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/viewmodels/regularization_form_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/fakes.dart';
import 'regularization_fixtures.dart';

class _Kit(final ChargesApi server) {
  late final api = FakeApiClient(server.call);
  late final exercises = ExercisesService(api);
  late final lookup = RegularizationLookupService(api);

  List<RecordedCall> writes() =>
      api.calls.where((c) => c.method != 'GET').toList();
}

_Kit _kit([ChargesApi? server]) => _Kit(server ?? ChargesApi());

void main() {
  group('nouvelle régularisation', () {
    final today = DateTime(2026, 12, 22);

    RegularizationFormViewModel form(_Kit k) => RegularizationFormViewModel(
      k.exercises,
      k.lookup,
      agencyOrgId,
      now: () => today,
    );

    Future<RegularizationFormViewModel> ready(_Kit k) async {
      final viewModel = form(k);
      await viewModel.search('Cam');
      await viewModel.pickTenant(viewModel.results.single);
      viewModel.setFrom(DateTime(2025));
      viewModel.setTo(DateTime(2025, 12, 31));
      return viewModel;
    }

    test('recherche : moins de deux caractères, aucun appel', () async {
      final k = _kit();
      final viewModel = form(k);
      await viewModel.search('C');
      expect(k.api.calls, isEmpty);
      expect(viewModel.results, isEmpty);
      expect(viewModel.searched, isFalse);
    });

    test('recherche : résultats puis aucun résultat', () async {
      final server = ChargesApi();
      final k = _kit(server);
      final viewModel = form(k);
      await viewModel.search('Cam');
      expect(viewModel.results.single.name, 'Camille Hernandez');
      expect(k.api.calls.single.query!['q'], 'Cam');
      server.parties = pageOf([]);
      await viewModel.search('Zzz');
      expect(viewModel.results, isEmpty);
      expect(viewModel.searched, isTrue);
    });

    test('recherche refusée : message du serveur, pas de résultat', () async {
      final server = ChargesApi();
      server.script['GET /parties'] = [
        refusal(503, 'unavailable', 'Indisponible.'),
      ];
      final viewModel = form(_kit(server));
      await viewModel.search('Cam');
      expect(viewModel.searchError, 'Indisponible.');
      expect(viewModel.results, isEmpty);
    });

    test(
      'locataire choisi : seuls ses baux de locataire, bail unique retenu',
      () async {
        final server = ChargesApi();
        server.tenancies = {
          'data': [
            tenancyJson(
              leases: [
                ...((tenancyJson()['leases']! as List)
                    .cast<Map<String, Object?>>()),
                {
                  'id': '01a1ef81-7300-7000-8000-000000000002',
                  'reference': 'BAIL-0099',
                  'role': 'guarantor',
                  'phase': 'active',
                  'main_unit': null,
                  'since': '2024-01-01',
                  'end_date': null,
                },
              ],
            ),
          ],
        };
        final k = _kit(server);
        final viewModel = form(k);
        await viewModel.search('Cam');
        await viewModel.pickTenant(viewModel.results.single);
        expect(viewModel.leases.single.id, leaseId);
        expect(viewModel.lease?.propertyId, propertyId);
        expect(viewModel.lease?.label, 'Résidence Roy · Apt 3B');
        expect(k.api.calls.last.query, {'parties[0]': tenantPartyId});
        viewModel.clearTenant();
        expect(viewModel.lease, isNull);
        expect(viewModel.leases, isEmpty);
      },
    );

    test('période : validations et prescription après trois ans', () async {
      final viewModel = form(_kit());
      expect(
        viewModel.periodError,
        'Indiquez le début et la fin de la période.',
      );
      viewModel.setFrom(DateTime(2025, 6));
      viewModel.setTo(DateTime(2025, 6));
      expect(viewModel.periodError, 'La fin doit être postérieure au début.');
      viewModel.setTo(DateTime(2025, 12, 31));
      expect(viewModel.periodError, isNull);
      expect(viewModel.prescriptionConcerned, isFalse);
      viewModel.setFrom(DateTime(2022));
      viewModel.setTo(DateTime(2022, 12, 31));
      expect(viewModel.prescriptionConcerned, isTrue);
      expect(
        viewModel.acknowledgementMissing,
        'Confirmez en connaissance de la prescription.',
      );
      viewModel.toggleAcknowledged();
      expect(viewModel.acknowledgementMissing, isNull);
    });

    test(
      'aperçu : exercice existant réutilisé, calcul avec clé, décompte du bail',
      () async {
        final k = _kit();
        final viewModel = await ready(k);
        expect(viewModel.valid, isTrue);
        expect(await viewModel.calculate(), isA<WriteDone>());
        final posts = k.writes();
        expect(posts.single.path, '$exercisePath/compute');
        expect(posts.single.headers!['Idempotency-Key'], isNotEmpty);
        expect(viewModel.preview!.exerciseId, exerciseId);
        expect(viewModel.preview!.statement!.balance.minor, 15000);
        expect(viewModel.preview!.hasItems, isTrue);
      },
    );

    test('aperçu : nouvelle période, exercice créé puis calculé', () async {
      final k = _kit();
      final viewModel = await ready(k);
      viewModel.setFrom(DateTime(2024));
      viewModel.setTo(DateTime(2024, 12, 31));
      expect(await viewModel.calculate(), isA<WriteDone>());
      final writes = k.writes();
      expect(writes.first.path, '$chargesPath/exercises');
      expect(writes.first.body, {
        'property_id': propertyId,
        'period_start': '2024-01-01',
        'period_end': '2025-01-01',
        'items': <Object?>[],
      });
      expect(writes.last.path, '$chargesPath/exercises/$newExerciseId/compute');
    });

    test('calcul refusé sans formulaire valide : aucune écriture', () async {
      final k = _kit();
      final viewModel = form(k);
      expect(await viewModel.calculate(), isA<WriteIgnored>());
      expect(k.writes(), isEmpty);
    });

    test(
      'émission : accusé demandé par le serveur, puis décompte ouvert',
      () async {
        final server = ChargesApi();
        server.script['POST /charges/exercises/$exerciseId/issue'] = [
          refusal(422, 'charges_prescription_ack_required', 'Prescription.'),
        ];
        final k = _kit(server);
        final viewModel = await ready(k);
        await viewModel.calculate();
        final refused = await viewModel.finalize() as WriteRefused;
        expect(refused.message, 'Prescription.');
        expect(viewModel.prescriptionConcerned, isTrue);
        viewModel.toggleAcknowledged();
        expect(await viewModel.finalize(), isA<WriteDone>());
        final issues = k.writes().where((c) => c.path.endsWith('/issue'));
        expect(issues.last.body, {'acknowledge_prescription': true});
        expect(viewModel.issuedStatementId, statementId);
      },
    );

    test('émission sans aperçu : ignorée', () async {
      final k = _kit();
      final viewModel = await ready(k);
      expect(await viewModel.finalize(), isA<WriteIgnored>());
      expect(k.writes(), isEmpty);
    });
  });
}

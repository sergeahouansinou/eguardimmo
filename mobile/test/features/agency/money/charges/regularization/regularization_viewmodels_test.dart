import 'dart:async';

import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_choices.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/exercise.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/exercise_input.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/models/regularization_filters.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/services/exercises_service.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/services/keys_service.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/services/statements_service.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/viewmodels/exercise_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/viewmodels/exercises_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/viewmodels/items_editor_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/viewmodels/keys_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/viewmodels/statement_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/charges/regularization/viewmodels/statements_overview_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/fakes.dart';
import 'regularization_fixtures.dart';

Future<List<UnitChoice>> _units(String propertyId) async => const [
  UnitChoice(unitA, 'Apt 3B'),
  UnitChoice(unitB, 'Apt 4A'),
];

class _Kit(final ChargesApi server) {
  late final api = FakeApiClient(server.call);
  late final exercises = ExercisesService(api);
  late final statements = StatementsService(api);
  late final keys = KeysService(api);
  ExerciseViewModel exercise() => ExerciseViewModel(
    exercises,
    statements,
    keys,
    _units,
    agencyOrgId,
    exerciseId,
  );

  List<RecordedCall> writes() =>
      api.calls.where((c) => c.method != 'GET').toList();
}

_Kit _kit([ChargesApi? server]) => _Kit(server ?? ChargesApi());

String get _issuePath => '/charges/exercises/$exerciseId/issue';

void main() {
  group('liste des exercices', () {
    test('chargée puis filtrée côté serveur', () async {
      final k = _kit();
      final viewModel = ExercisesViewModel(k.exercises, agencyOrgId);
      await viewModel.load();
      expect(viewModel.state.dataOrNull, hasLength(1));
      await viewModel.selectStatus(ExerciseStatus.issued);
      await viewModel.selectProperty(propertyId);
      final queries = [for (final c in k.api.calls) c.query!];
      expect(queries.last['status'], 'issued');
      expect(queries.last['property_id'], propertyId);
      expect(queries.first.containsKey('status'), isFalse);
    });

    test('liste vide : chargée sans élément, pas d’échec', () async {
      final server = ChargesApi()..exerciseList = pageOf([]);
      final viewModel = ExercisesViewModel(_kit(server).exercises, agencyOrgId);
      await viewModel.load();
      expect(viewModel.state, isA<Loaded<dynamic>>());
      expect(viewModel.state.dataOrNull, isEmpty);
    });

    test('erreur serveur : message affiché, reprise possible', () async {
      final server = ChargesApi();
      server.script['GET /charges/exercises'] = [
        refusal(503, 'unavailable', 'Service momentanément indisponible.'),
      ];
      final viewModel = ExercisesViewModel(_kit(server).exercises, agencyOrgId);
      await viewModel.load();
      expect(viewModel.state, isA<Failed<dynamic>>());
      expect(
        (viewModel.state as Failed<dynamic>).message,
        'Service momentanément indisponible.',
      );
      await viewModel.load();
      expect(viewModel.state, isA<Loaded<dynamic>>());
    });
  });

  group('fiche d’exercice', () {
    test('charge l’exercice, les clés du bien et les lots', () async {
      final viewModel = _kit().exercise();
      await viewModel.load();
      final view = viewModel.state.dataOrNull!;
      expect(view.detail.items, hasLength(1));
      expect(view.keys, hasLength(2));
      expect(
        view.targetLabel(view.detail.items.single),
        'Clé : Tantièmes d’eau',
      );
    });

    test('calcul : POST, relecture, biens exclus conservés', () async {
      final k = _kit();
      final viewModel = k.exercise();
      await viewModel.load();
      expect(await viewModel.compute(), isA<WriteDone>());
      final posts = k.writes();
      expect(posts.single.path, '$exercisePath/compute');
      expect(posts.single.headers!['Idempotency-Key'], isNotEmpty);
      final detail = viewModel.state.dataOrNull!.detail;
      expect(detail.exercise.status, ExerciseStatus.computed);
      expect(detail.excluded.single.reason, 'flat_rate');
      expect(detail.statements, hasLength(1));
    });

    test(
      'émission refusée pour prescription, puis renvoyée avec l’accusé',
      () async {
        final server = ChargesApi();
        server.script['POST $_issuePath'] = [
          refusal(
            422,
            'charges_prescription_ack_required',
            'La fin de cet exercice date de plus de 3 ans.',
          ),
        ];
        final k = _kit(server);
        final viewModel = k.exercise();
        await viewModel.load();
        final first = await viewModel.issue();
        expect(first, isA<WriteRefused>());
        expect(
          (first as WriteRefused).message,
          'La fin de cet exercice date de plus de 3 ans.',
        );
        expect(viewModel.acknowledgementRequired, isTrue);
        final second = await viewModel.issue(acknowledge: true);
        expect(second, isA<WriteDone>());
        expect(viewModel.acknowledgementRequired, isFalse);
        final bodies = [for (final c in k.writes()) c.body];
        expect(bodies, [
          <String, Object?>{},
          {'acknowledge_prescription': true},
        ]);
        final keys = {
          for (final c in k.writes()) c.headers!['Idempotency-Key'],
        };
        expect(keys, hasLength(2));
        expect(
          viewModel.state.dataOrNull!.detail.exercise.status,
          ExerciseStatus.issued,
        );
      },
    );

    test('double soumission : la seconde émission est ignorée', () async {
      final gate = Completer<Object?>();
      final server = ChargesApi();
      server.script['POST $_issuePath'] = [gate.future];
      final k = _kit(server);
      final viewModel = k.exercise();
      await viewModel.load();
      final first = viewModel.issue();
      await Future<void>.delayed(Duration.zero);
      expect(await viewModel.issue(), isA<WriteIgnored>());
      expect(viewModel.busy, isTrue);
      gate.complete({'data': exerciseViewJson(status: 'issued')});
      expect(await first, isA<WriteDone>());
      expect(k.writes(), hasLength(1));
    });

    test(
      'même demande après une panne réseau : même clé d’idempotence',
      () async {
        final server = ChargesApi();
        server.script['POST /charges/exercises/$exerciseId/compute'] = [
          networkFailure(),
        ];
        final k = _kit(server);
        final viewModel = k.exercise();
        await viewModel.load();
        expect(await viewModel.compute(), isA<WriteRefused>());
        expect(await viewModel.compute(), isA<WriteDone>());
        final keys = [
          for (final c in k.writes()) c.headers!['Idempotency-Key'],
        ];
        expect(keys.first, keys.last);
      },
    );

    test(
      'double authentification requise : message qui dit quoi faire',
      () async {
        final server = ChargesApi();
        server.script['POST /charges/exercises/$exerciseId/discard'] = [
          refusal(
            403,
            'charges_two_factor_required',
            'Double authentification requise',
          ),
        ];
        final viewModel = _kit(server).exercise();
        await viewModel.load();
        final result = await viewModel.discard() as WriteRefused;
        expect(result.status, 403);
        expect(result.message, contains('double authentification'));
        expect(result.message, contains('reconnectez-vous'));
      },
    );

    test('reprise d’un décompte en échec', () async {
      final k = _kit();
      final viewModel = k.exercise();
      await viewModel.load();
      expect(
        await viewModel.retryStatement(failedStatementId),
        isA<WriteDone>(),
      );
      expect(
        k.writes().single.path,
        '$chargesPath/statements/$failedStatementId/retry',
      );
    });
  });

  group('édition des postes', () {
    final detail = ExerciseDetail.fromJson(exerciseViewJson());

    ItemsEditorViewModel editor(_Kit k) => ItemsEditorViewModel(
      k.exercises,
      k.keys,
      _units,
      agencyOrgId,
      'EUR',
      detail,
    );

    test('charge les dépenses récupérables, clés et lots', () async {
      final server = ChargesApi()
        ..expenses = pageOf([
          expenseJson(),
          expenseJson(id: failedStatementId, recoverable: 0),
        ]);
      final viewModel = editor(_kit(server));
      await viewModel.load();
      final data = viewModel.state.dataOrNull!;
      expect(data.expenses.map((e) => e.id), [expenseId]);
      expect(data.keys, hasLength(2));
      expect(viewModel.drafts.single.label, 'Eau froide');
    });

    test(
      'enregistrement : PATCH avec verrou de version et poste modifié',
      () async {
        final k = _kit();
        final viewModel = editor(k);
        await viewModel.load();
        viewModel.put(
          const ItemDraft(
            label: 'Chauffage',
            rubric: 'heating',
            keyId: keyId,
            unitId: null,
            sources: [SourceDraft(expenseId, amountText: '500')],
          ),
        );
        expect(viewModel.dirty, isTrue);
        expect(await viewModel.save(), isA<WriteDone>());
        final patch = k.writes().single;
        expect(patch.method, 'PATCH');
        expect(patch.path, exercisePath);
        final body = patch.body! as Map<String, Object?>;
        expect(body['lock_version'], 3);
        final items = body['items']! as List<Object?>;
        expect(items, hasLength(2));
        expect((items.last! as Map<String, Object?>)['sources'], [
          {'kind': 'expense', 'id': expenseId, 'amount': 50000},
        ]);
        expect(viewModel.dirty, isFalse);
      },
    );

    test('montant illisible : refus local, aucun envoi', () async {
      final k = _kit();
      final viewModel = editor(k);
      await viewModel.load();
      viewModel.put(
        const ItemDraft(
          label: 'Eau',
          rubric: 'water',
          keyId: keyId,
          unitId: null,
          sources: [SourceDraft(expenseId, amountText: 'beaucoup')],
        ),
        index: 0,
      );
      final result = await viewModel.save() as WriteRefused;
      expect(result.message, ItemsEditorViewModel.unreadable);
      expect(k.writes(), isEmpty);
    });

    test('409 verrou périmé : message du serveur, poste conservé', () async {
      final server = ChargesApi();
      server.script['PATCH /charges/exercises/$exerciseId'] = [
        refusal(
          409,
          'charges_stale_version',
          'Cet exercice a changé depuis votre lecture.',
        ),
      ];
      final viewModel = editor(_kit(server));
      await viewModel.load();
      final result = await viewModel.save() as WriteRefused;
      expect(result.status, 409);
      expect(viewModel.drafts, hasLength(1));
    });

    test('suppression d’un poste', () async {
      final viewModel = editor(_kit());
      await viewModel.load();
      viewModel.remove(0);
      expect(viewModel.drafts, isEmpty);
      expect(viewModel.dirty, isTrue);
    });
  });

  group('vue d’ensemble des décomptes', () {
    test(
      'statut, bien et recherche changent la requête et repartent de la page 1',
      () async {
        final k = _kit();
        final viewModel = StatementsOverviewViewModel(
          k.statements,
          agencyOrgId,
        );
        await viewModel.load();
        await viewModel.selectStatus(RegularizationStatusFilter.toIssue);
        await viewModel.selectProperty(propertyId);
        await viewModel.search('Hernandez');
        final last = k.api.calls.last.query!;
        expect(last['tab'], 'draft');
        expect(last['property'], propertyId);
        expect(last['q'], 'Hernandez');
        expect(last['page'], 1);
      },
    );

    test(
      '« À émettre » et « Échecs » se distinguent par le statut des lignes',
      () async {
        final server = ChargesApi()
          ..overview = overviewJson(
            rows: [
              overviewRowJson(state: 'draft', status: 'computed'),
              overviewRowJson(
                id: failedStatementId,
                state: 'draft',
                status: 'failed',
              ),
            ],
            total: 2,
          );
        final viewModel = StatementsOverviewViewModel(
          _kit(server).statements,
          agencyOrgId,
        );
        await viewModel.load();
        await viewModel.selectStatus(RegularizationStatusFilter.toIssue);
        final overview = viewModel.state.dataOrNull!;
        expect(
          [for (final r in viewModel.visibleRows(overview)) r.id],
          [statementId],
        );
        await viewModel.selectStatus(RegularizationStatusFilter.failed);
        expect(
          [
            for (final r in viewModel.visibleRows(viewModel.state.dataOrNull!))
              r.id,
          ],
          [failedStatementId],
        );
      },
    );

    test('résultat : complément, remboursement, équilibré', () async {
      final server = ChargesApi()
        ..overview = overviewJson(
          rows: [
            overviewRowJson(balance: 15000),
            overviewRowJson(id: failedStatementId, balance: -4000),
            overviewRowJson(id: newExerciseId, balance: 0),
          ],
          total: 3,
        );
      final viewModel = StatementsOverviewViewModel(
        _kit(server).statements,
        agencyOrgId,
      );
      await viewModel.load();
      Future<List<String>> ids(BalanceKind kind) async {
        await viewModel.selectKind(kind);
        return [
          for (final r in viewModel.visibleRows(viewModel.state.dataOrNull!))
            r.id,
        ];
      }

      expect(await ids(BalanceKind.claim), [statementId]);
      expect(await ids(BalanceKind.refund), [failedStatementId]);
      expect(await ids(BalanceKind.balanced), [newExerciseId]);
      await viewModel.resetFilters();
      expect(viewModel.kind, BalanceKind.all);
      expect(viewModel.visibleRows(viewModel.state.dataOrNull!), hasLength(3));
    });

    test('filtre côté client : toutes les pages sont chargées', () async {
      final server = ChargesApi()
        ..overview = overviewJson(lastPage: 2, total: 2);
      final k = _kit(server);
      final viewModel = StatementsOverviewViewModel(k.statements, agencyOrgId);
      await viewModel.load();
      server.script['GET /charges/statements/overview'] = [
        overviewJson(lastPage: 2, total: 2),
        overviewJson(
          page: 2,
          lastPage: 2,
          total: 2,
          rows: [overviewRowJson(id: failedStatementId)],
        ),
      ];
      await viewModel.selectKind(BalanceKind.claim);
      expect(viewModel.state.dataOrNull!.rows, hasLength(2));
      expect(k.api.calls.last.query!['page'], 2);
    });

    test(
      'exercice : année choisie transmise, années du serveur conservées',
      () async {
        final k = _kit();
        final viewModel = StatementsOverviewViewModel(
          k.statements,
          agencyOrgId,
        );
        await viewModel.load();
        expect(viewModel.years, [2025, 2024]);
        await viewModel.selectYear(2024);
        expect(k.api.calls.last.query!['year'], 2024);
      },
    );

    test('suite : page suivante ajoutée, échec conservant la liste', () async {
      final server = ChargesApi()
        ..overview = overviewJson(lastPage: 2, total: 2);
      final k = _kit(server);
      final viewModel = StatementsOverviewViewModel(k.statements, agencyOrgId);
      await viewModel.load();
      server.script['GET /charges/statements/overview'] = [
        refusal(503, 'unavailable', 'Indisponible.'),
      ];
      await viewModel.loadMore();
      expect(viewModel.moreError, 'Indisponible.');
      expect(viewModel.state.dataOrNull!.rows, hasLength(1));
      server.overview = overviewJson(
        page: 2,
        lastPage: 2,
        total: 2,
        rows: [overviewRowJson(id: failedStatementId)],
      );
      await viewModel.loadMore();
      expect(viewModel.state.dataOrNull!.rows, hasLength(2));
      expect(viewModel.moreError, isNull);
      expect(k.api.calls.last.query!['page'], 2);
    });

    test('aucun décompte : état chargé et vide', () async {
      final server = ChargesApi()..overview = overviewJson(rows: [], total: 0);
      final viewModel = StatementsOverviewViewModel(
        _kit(server).statements,
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.rows, isEmpty);
    });
  });

  group('fiche de décompte', () {
    StatementViewModel statement(_Kit k) =>
        StatementViewModel(k.statements, k.exercises, agencyOrgId, statementId);

    test('fiche : décompte et exercice lus ensemble', () async {
      final viewModel = statement(_kit());
      await viewModel.load();
      final view = viewModel.state.dataOrNull!;
      expect(view.statement.summary.id, statementId);
      expect(view.exercise.propertyId, propertyId);
      expect(view.tenantName, isNull);
    });

    test('plan d’échelonnement : corps, relecture avec le plan', () async {
      final k = _kit();
      final viewModel = statement(k);
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.statement.canPlan, isTrue);
      final result = await viewModel.recordPlan(
        const PlanInput(PlanBasis.agreement, 'Accord écrit'),
      );
      expect(result, isA<WriteDone>());
      expect(k.writes().single.body, {
        'basis': 'agreement',
        'reason': 'Accord écrit',
      });
      expect(viewModel.state.dataOrNull!.statement.canPlan, isFalse);
    });

    test('plan refusé : 422 avec ses erreurs par champ', () async {
      final server = ChargesApi();
      server.script['POST /charges/statements/$statementId/installment-plan'] =
          [
            refusal(
              422,
              'charges_plan_invalid',
              'Échéancier impossible.',
              fieldErrors: {
                'reason': ['Le motif est trop court.'],
              },
            ),
          ];
      final viewModel = statement(_kit(server));
      await viewModel.load();
      final result = await viewModel.recordPlan(
        const PlanInput(PlanBasis.lateStatement, 'ok'),
      ) as WriteRefused;
      expect(result.fieldErrors['reason'], ['Le motif est trop court.']);
    });

    test('rectification : nouvel exercice conservé', () async {
      final k = _kit();
      final viewModel = statement(k);
      await viewModel.load();
      expect(await viewModel.rectify('Facture omise'), isA<WriteDone>());
      expect(viewModel.rectificationId, newExerciseId);
      expect(k.writes().single.body, {'reason': 'Facture omise'});
    });

    test('justificatif visible du locataire : PATCH puis relecture', () async {
      final k = _kit();
      final viewModel = statement(k);
      await viewModel.load();
      expect(
        await viewModel.shareFile(fileId, visible: true),
        isA<WriteDone>(),
      );
      expect(k.writes().single.body, {'tenant_visible': true});
      expect(
        viewModel.state.dataOrNull!.statement.files.single.tenantVisible,
        isTrue,
      );
    });

    test('décompte absent : 404 affiché', () async {
      final server = ChargesApi();
      server.script['GET /charges/statements/$statementId'] = [
        refusal(404, 'not_found', 'Décompte introuvable.'),
      ];
      final viewModel = statement(_kit(server));
      await viewModel.load();
      expect(
        (viewModel.state as Failed<dynamic>).message,
        'Décompte introuvable.',
      );
    });
  });

  group('clés de répartition', () {
    KeysViewModel keysOf(_Kit k) =>
        KeysViewModel(k.keys, _units, agencyOrgId, propertyId);

    test('liste et lots du bien', () async {
      final viewModel = keysOf(_kit());
      await viewModel.load();
      expect(viewModel.state.dataOrNull, hasLength(2));
      expect(viewModel.units, hasLength(2));
    });

    test('création : corps et relecture', () async {
      final k = _kit();
      final viewModel = keysOf(k);
      await viewModel.load();
      final result = await viewModel.create(
        label: 'Surfaces',
        kind: KeyKind.surface,
        validFrom: '2025-01-01',
        shares: const [],
      );
      expect(result, isA<WriteDone>());
      expect(k.writes().single.body, {
        'label': 'Surfaces',
        'kind': 'surface',
        'valid_from': '2025-01-01',
        'shares': <Object?>[],
      });
    });

    test('clé archivée refusée : message serveur', () async {
      final server = ChargesApi();
      server.script['POST /charges/properties/$propertyId/charge-keys/$keyId/archive'] =
          [refusal(409, 'charge_key_archived', 'Cette clé est déjà archivée.')];
      final viewModel = keysOf(_kit(server));
      await viewModel.load();
      final key = viewModel.state.dataOrNull!.first;
      final result = await viewModel.archive(key) as WriteRefused;
      expect(result.message, 'Cette clé est déjà archivée.');
    });
  });

  test('ApiException : le code du serveur reste lisible', () {
    final error = refusal(409, 'charge_exercise_overlap', 'Chevauchement.');
    expect(error, isA<ApiException>());
    expect(error.isConflict, isTrue);
  });
}

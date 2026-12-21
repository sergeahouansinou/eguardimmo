import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/reports/models/report_commands.dart';
import 'package:eguardimmo/features/agency/reports/models/report_enums.dart';
import 'package:eguardimmo/features/agency/reports/models/report_periods.dart';
import 'package:eguardimmo/features/agency/reports/models/reports_board.dart';
import 'package:eguardimmo/features/agency/reports/services/reports_service.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/new_report_viewmodel.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/report_viewmodel.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/reports_list_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'reports_harness.dart';

({ReportsApi server, FakeApiClient api, ReportsService service}) _build() {
  final server = ReportsApi();
  final api = FakeApiClient(server.call);
  return (server: server, api: api, service: ReportsService(api));
}

Future<ReportViewModel> _loaded(
  ({ReportsApi server, FakeApiClient api, ReportsService service}) t,
  String id,
) async {
  final viewModel = ReportViewModel(t.service, orgId, id);
  await viewModel.load();
  return viewModel;
}

void main() {
  group('liste', () {
    test('année : filtre envoyé au serveur en bornes de calendrier', () async {
      final t = _build();
      final viewModel = ReportsListViewModel(t.service, orgId);
      await viewModel.load();
      await viewModel.selectYear(2026);
      expect(t.api.calls.last.query?['from'], '2026-01-01');
      expect(t.api.calls.last.query?['to'], '2026-12-31');
      await viewModel.selectYear(null);
      expect(t.api.calls.last.query?.containsKey('from'), isFalse);
      expect(viewModel.state.dataOrNull!.reports, hasLength(2));
    });

    test('erreur serveur : état Failed, pas de liste vide', () async {
      final t = _build();
      t.server.overrides['GET /reporting/management-reports'] = forbidden();
      final viewModel = ReportsListViewModel(t.service, orgId);
      await viewModel.load();
      expect(viewModel.state, isA<Failed<Object?>>());
    });
  });

  group('fiche', () {
    test('publication : Idempotency-Key, puis relecture de la fiche', () async {
      final t = _build();
      final viewModel = await _loaded(t, generatedId);
      final result = await viewModel.publish();
      expect(result, isA<WriteDone>());
      final post = t.api.calls.singleWhere((c) => c.method == 'POST');
      expect(post.path, endsWith('/$generatedId/publish'));
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(post.body, <String, Object?>{});
      expect(viewModel.state.dataOrNull!.report.status, ReportStatus.published);
    });

    test('programmation : date future envoyée en UTC', () async {
      final t = _build();
      final viewModel = await _loaded(t, generatedId);
      final moment = DateTime.utc(2026, 12, 28, 9);
      await viewModel.schedule(moment);
      final post = t.api.calls.singleWhere((c) => c.method == 'POST');
      expect(post.body, {'scheduled_for': moment.toIso8601String()});
    });

    test('modification : lock_version de la fiche lue', () async {
      final t = _build();
      final viewModel = await _loaded(t, generatedId);
      await viewModel.update(
        const UpdateReportCommand(
          sections: [ReportSection.rent],
          options: ReportOptions(),
          notify: false,
        ),
      );
      final patch = t.api.calls.singleWhere((c) => c.method == 'PATCH');
      expect((patch.body! as Map<String, Object?>)['lock_version'], 2);
      expect((patch.body! as Map<String, Object?>)['sections'], ['rent']);
    });

    test('409 fiche modifiée : refus expliqué et fiche relue', () async {
      final t = _build();
      final viewModel = await _loaded(t, generatedId);
      t.server.overrides['POST /reporting/management-reports/$generatedId/publish'] =
          apiProblem('agency/reports/problem_stale_version', status: 409);
      final result = await viewModel.publish();
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).status, 409);
      expect(result.message, contains('modifié'));
      expect(
        t.api.calls.where(
          (c) => c.method == 'GET' && c.path.endsWith(generatedId),
        ),
        hasLength(2),
      );
    });

    test('brouillon non généré : la publication est refusée avec le message du serveur', () async {
      final t = _build();
      final viewModel = await _loaded(t, draftId);
      t.server.overrides['POST /reporting/management-reports/$draftId/publish'] =
          apiProblem('agency/reports/problem_not_generated', status: 409);
      final result = await viewModel.publish();
      expect(result, isA<WriteRefused>());
    });

    test('rectification : identifiant du rectificatif conservé', () async {
      final t = _build();
      final viewModel = await _loaded(t, generatedId);
      await viewModel.rectify('Erreur de montant sur novembre');
      expect(viewModel.rectificationId, rectifiedId);
      final post = t.api.calls.singleWhere((c) => c.method == 'POST');
      expect(post.body, {'reason': 'Erreur de montant sur novembre'});
    });

    test('rectificatif déjà ouvert : refus, pas d’identifiant', () async {
      final t = _build();
      final viewModel = await _loaded(t, generatedId);
      t.server.overrides['POST /reporting/management-reports/$generatedId/rectify'] =
          apiProblem('agency/reports/problem_rectify_open', status: 409);
      final result = await viewModel.rectify('Erreur de montant sur novembre');
      expect(result, isA<WriteRefused>());
      expect(viewModel.rectificationId, isNull);
    });

    test('fiche absente : état Failed', () async {
      final t = _build();
      final viewModel = await _loaded(
        t,
        '01a29880-0000-7000-8000-000000000000',
      );
      expect(viewModel.state, isA<Failed<Object?>>());
    });
  });

  group('création', () {
    NewReportViewModel build(
      ({ReportsApi server, FakeApiClient api, ReportsService service}) t,
    ) => NewReportViewModel(
      t.service,
      orgId,
      ReportPeriods.lastMonth(today),
      () => today,
    );

    void withMandantToProduce(ReportsApi server) {
      final board = apiObject('agency/reports/reports_board');
      final data = Map<String, Object?>.of(
        board['data']! as Map<String, Object?>,
      );
      final rows = (data['rows']! as List<Object?>)
          .cast<Map<String, Object?>>();
      data['rows'] = [
        {...rows.first, 'status': 'to_generate', 'report': null},
      ];
      server.overrides['GET /reporting/management-reports/overview'] = {
        'data': data,
      };
    }

    test('mandants à produire : tous cochés au chargement', () async {
      final t = _build();
      withMandantToProduce(t.server);
      final viewModel = build(t);
      await viewModel.load();
      expect(viewModel.selected, {mandantId});
      expect(viewModel.canSubmit, isTrue);
    });

    test('envoi : clé d’idempotence, corps et nouvelle lecture', () async {
      final t = _build();
      withMandantToProduce(t.server);
      final viewModel = build(t);
      await viewModel.load();
      final result = await viewModel.submit();
      expect(result, isA<WriteDone>());
      final post = t.api.calls.singleWhere((c) => c.method == 'POST');
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      final body = post.body! as Map<String, Object?>;
      expect(body['mandant_ids'], [mandantId]);
      expect(body['period_start'], '2026-11-01');
      expect(body['mode'], 'generate');
      expect(viewModel.outcomes.single.failed, isFalse);
    });

    test('409 chevauchement : message clair sur la période', () async {
      final t = _build();
      withMandantToProduce(t.server);
      t.server.overrides['POST /reporting/management-reports'] = problem(
        409,
        'report_period_overlap',
        'Une erreur est survenue (code 409).',
      );
      final viewModel = build(t);
      await viewModel.load();
      final result = await viewModel.submit();
      expect((result as WriteRefused).message, contains('couvre déjà'));
    });

    test('422 par champ : le message du serveur est gardé', () async {
      final t = _build();
      withMandantToProduce(t.server);
      t.server.overrides['POST /reporting/management-reports'] = apiProblem(
        'agency/reports/problem_validation_store',
        status: 422,
      );
      final viewModel = build(t);
      await viewModel.load();
      final result = await viewModel.submit() as WriteRefused;
      expect(result.fieldErrors['mandant_ids'], isNotEmpty);
    });

    test('période en cours : envoi bloqué avant tout appel', () async {
      final t = _build();
      withMandantToProduce(t.server);
      final viewModel = build(t);
      await viewModel.load();
      await viewModel.selectPeriod(ReportPeriods.monthContaining(today));
      expect(viewModel.periodError, contains('terminée'));
      expect(viewModel.canSubmit, isFalse);
      expect(await viewModel.submit(), isA<WriteIgnored>());
      expect(t.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    test('aucune section : la dernière ne peut pas être retirée', () async {
      final t = _build();
      final viewModel = build(t);
      for (final section in ReportSection.values) {
        viewModel.toggleSection(section);
      }
      expect(viewModel.sections, hasLength(1));
    });

    test('un mandant refusé par le serveur reste signalé', () async {
      final t = _build();
      withMandantToProduce(t.server);
      t.server.overrides['POST /reporting/management-reports'] = apiFixture(
        'agency/reports/report_store_overlap',
      );
      final viewModel = build(t);
      await viewModel.load();
      await viewModel.submit();
      expect(viewModel.outcomes.single.failed, isTrue);
      expect(viewModel.outcomes.single.errorDetail, contains('couvre déjà'));
    });
  });

  test('BoardState : valeur inconnue refusée', () {
    expect(() => BoardState.parse('x'), throwsFormatException);
  });
}

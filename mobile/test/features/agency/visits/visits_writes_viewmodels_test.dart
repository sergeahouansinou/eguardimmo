import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/visits/listings/models/lead.dart';
import 'package:eguardimmo/features/agency/visits/listings/services/leads_service.dart';
import 'package:eguardimmo/features/agency/visits/listings/viewmodels/leads_viewmodel.dart';
import 'package:eguardimmo/features/agency/visits/models/visit_draft.dart';
import 'package:eguardimmo/features/agency/visits/models/visit_event.dart';
import 'package:eguardimmo/features/agency/visits/models/visit_form_args.dart';
import 'package:eguardimmo/features/agency/visits/services/visits_service.dart';
import 'package:eguardimmo/features/agency/visits/viewmodels/guarded_writes.dart';
import 'package:eguardimmo/features/agency/visits/viewmodels/visit_form_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'support/visits_api.dart';

typedef _Setup = ({FakeApiClient client, VisitsApi server});

_Setup _setup() {
  final server = VisitsApi();
  return (client: FakeApiClient(server.call), server: server);
}

VisitDraft _draft({DateTime? day}) => VisitDraft(
  prospectName: 'Mme Koffi',
  day: day ?? DateTime(2026, 11, 20),
  time: '10:00',
  durationMinutes: 30,
);

void main() {
  late String org;
  setUp(() => org = agencyOrgId);

  group('formulaire visite', () {
    VisitFormViewModel form(
      _Setup s, {
      VisitEvent? event,
      VisitPrefill? prefill,
    }) => VisitFormViewModel(
      VisitsService(s.client),
      LeadsService(s.client),
      org,
      event: event,
      prefill: prefill,
    );

    test('création : POST kind=visit puis identifiant de la visite', () async {
      final s = _setup();
      final result = await form(s).save(_draft());
      final saved = (result as Saved<VisitSaved>).value;
      expect(saved.eventId, visitId);
      expect(saved.leadFailure, isNull);
      final post = s.server.writesTo('POST', s.server.planning).single;
      expect((post.body! as Map)['kind'], 'visit');
      expect((post.body! as Map)['title'], 'Visite — Mme Koffi');
    });

    test(
      'depuis une demande : la demande est marquée répondue avec event_id',
      () async {
        final s = _setup();
        final result = await form(
          s,
          prefill: const VisitPrefill(leadId: leadId, prospectName: 'Marie K.'),
        ).save(_draft());
        expect((result as Saved<VisitSaved>).value.leadFailure, isNull);
        final answer = s.server
            .writesTo('POST', '${s.server.listings}/leads/$leadId/answer')
            .single;
        expect(answer.body, {'event_id': visitId});
      },
    );

    test('la demande en échec n’annule pas la visite créée', () async {
      final s = _setup();
      s.server.script['POST /listings/leads/$leadId/answer'] = [
        VisitsApi.refusal('problem_lead_not_found', status: 404),
      ];
      final result = await form(
        s,
        prefill: const VisitPrefill(leadId: leadId),
      ).save(_draft());
      final saved = (result as Saved<VisitSaved>).value;
      expect(saved.eventId, visitId);
      expect(saved.leadFailure, isNotNull);
    });

    test('modification : PATCH avec la version lue', () async {
      final s = _setup();
      final event = VisitEvent.fromJson(
        (apiObject('agency/visits/event_planned'))['data']!
            as Map<String, Object?>,
      );
      final result = await form(s, event: event).save(_draft());
      expect(result, isA<Saved<VisitSaved>>());
      final patch = s.server.writesTo('PATCH', s.server.eventPath).single;
      expect((patch.body! as Map)['lock_version'], 3);
      expect((patch.body! as Map).containsKey('kind'), isFalse);
    });

    test('un double appui ne crée qu’une visite', () async {
      final s = _setup();
      final viewModel = form(s);
      final first = viewModel.save(_draft());
      final second = await viewModel.save(_draft());
      expect(second, isA<SaveIgnored<VisitSaved>>());
      await first;
      expect(s.server.writesTo('POST', s.server.planning), hasLength(1));
    });

    test(
      '422 : les erreurs de champ sont rendues, pas un message générique',
      () async {
        final s = _setup();
        s.server.script['POST /planning/events'] = [
          VisitsApi.refusal('problem_validation_prospect', status: 422),
        ];
        final result = await form(s).save(_draft());
        final refused = result as SaveRefused<VisitSaved>;
        expect(refused.fieldErrors['prospect_name'], [
          'Le nom du prospect est trop long.',
        ]);
        expect(refused.fieldErrors['starts_on'], isNotEmpty);
      },
    );

    test('planning_link_invalid est expliqué', () async {
      final s = _setup();
      s.server.script['POST /planning/events'] = [
        VisitsApi.refusal('problem_link_invalid', status: 422),
      ];
      final result = await form(s).save(_draft());
      expect(
        (result as SaveRefused<VisitSaved>).message,
        contains('bien ou le lot'),
      );
    });

    test('panne réseau à la création : l’utilisateur est prévenu d’un doublon possible', () async {
      final s = _setup();
      s.server.script['POST /planning/events'] = [networkFailure()];
      final result = await form(s).save(_draft());
      expect(
        (result as SaveRefused<VisitSaved>).message,
        contains('vérifiez l’agenda'),
      );
    });
  });

  group('demandes du marché', () {
    LeadsViewModel leadsOf(_Setup s) =>
        LeadsViewModel(LeadsService(s.client), org);

    test('charge la première page, puis la suivante par curseur', () async {
      final s = _setup();
      final viewModel = leadsOf(s);
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.items, hasLength(2));
      expect(viewModel.state.dataOrNull!.hasMore, isTrue);
      await viewModel.loadMore();
      expect(s.client.calls.last.query?['cursor'], 'eyJpZCI6ImIyIn0');
      final data = viewModel.state.dataOrNull!;
      expect(data.items, hasLength(3));
      expect(data.hasMore, isFalse);
    });

    test('le filtre « nouvelles » interroge status=new', () async {
      final s = _setup();
      s.server.leads = apiFixture('agency/visits/leads_new_only');
      final viewModel = leadsOf(s);
      await viewModel.load();
      await viewModel.select(LeadFilter.fresh);
      expect(s.client.calls.last.query?['status'], 'new');
      expect(viewModel.state.dataOrNull!.items, hasLength(1));
    });

    test(
      'marquer comme répondu envoie event_id null et remplace la ligne',
      () async {
        final s = _setup();
        final viewModel = leadsOf(s);
        await viewModel.load();
        final lead = viewModel.state.dataOrNull!.items.first;
        final result = await viewModel.answer(lead);
        expect(result, isA<Saved<Lead>>());
        final post = s.server
            .writesTo('POST', '${s.server.listings}/leads/$leadId/answer')
            .single;
        expect(post.body, {'event_id': null});
        expect(
          viewModel.state.dataOrNull!.items.first.status,
          LeadStatus.answered,
        );
      },
    );

    test('la demande répondue disparaît du filtre « nouvelles »', () async {
      final s = _setup();
      s.server.leads = apiFixture('agency/visits/leads_new_only');
      final viewModel = leadsOf(s);
      await viewModel.select(LeadFilter.fresh);
      final lead = viewModel.state.dataOrNull!.items.single;
      await viewModel.answer(lead);
      expect(viewModel.state.dataOrNull!.items, isEmpty);
    });

    test('404 : l’échec est expliqué et la liste conservée', () async {
      final s = _setup();
      final viewModel = leadsOf(s);
      await viewModel.load();
      final lead = viewModel.state.dataOrNull!.items.first;
      s.server.script['POST /listings/leads/$leadId/answer'] = [
        VisitsApi.refusal('problem_lead_not_found', status: 404),
      ];
      final result = await viewModel.answer(lead);
      expect((result as SaveRefused<Lead>).status, 404);
      expect(viewModel.state.dataOrNull!.items, hasLength(2));
    });

    test(
      'route absente (backend ancien) : message clair, pas un code HTTP',
      () async {
        final s = _setup();
        s.server.script['GET /listings/leads'] = [
          apiProblem('agency/visits/problem_route_missing', status: 404),
        ];
        final viewModel = leadsOf(s);
        await viewModel.load();
        final failed = viewModel.state as Failed<LeadsList>;
        expect(failed.message, contains('pas encore disponibles'));
      },
    );

    test(
      'un rôle sans accès aux annonces reçoit le refus du serveur',
      () async {
        final s = _setup();
        s.server.script['GET /listings/leads'] = [
          VisitsApi.refusal('problem_role_forbidden', status: 403),
        ];
        final viewModel = leadsOf(s);
        await viewModel.load();
        expect(viewModel.state, isA<Failed<LeadsList>>());
      },
    );
  });
}

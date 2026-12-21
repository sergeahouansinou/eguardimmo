import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/visits/models/visit_status.dart';
import 'package:eguardimmo/features/agency/visits/services/visits_service.dart';
import 'package:eguardimmo/features/agency/visits/viewmodels/guarded_writes.dart';
import 'package:eguardimmo/features/agency/visits/viewmodels/visit_viewmodel.dart';
import 'package:eguardimmo/features/agency/visits/viewmodels/visits_agenda_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import 'support/visits_api.dart';

typedef _Setup = ({FakeApiClient client, VisitsApi server});

_Setup _setup() {
  final server = VisitsApi();
  return (client: FakeApiClient(server.call), server: server);
}

final _clock = AppClock(read: () => Fixtures.today);

void main() {
  late String org;
  setUp(() => org = agencyOrgId);

  group('agenda', () {
    test('« à venir » charge [aujourd’hui, +62 j) avec kind=visit', () async {
      final (:client, :server) = _setup();
      final agenda = VisitsAgendaViewModel(
        VisitsService(client),
        org,
        _clock,
        direction: AgendaDirection.upcoming,
      );
      await agenda.load();
      final call = client.calls.single;
      expect(call.query, {
        'from': '2026-11-15',
        'to': '2027-01-16',
        'kind': 'visit',
      });
      final data = agenda.state.dataOrNull!;
      expect(data.items.map((v) => v.eventId.substring(v.eventId.length - 2)), [
        'e1',
        'e2',
        'e3',
      ]);
      expect(data.to, DateTime(2027, 1, 16));
      expect(server.writes, isEmpty);
    });

    test('« passées » charge [−62 j, aujourd’hui) et ajoute une fenêtre plus ancienne', () async {
      final (:client, server: _) = _setup();
      final agenda = VisitsAgendaViewModel(
        VisitsService(client),
        org,
        _clock,
        direction: AgendaDirection.past,
      );
      await agenda.load();
      expect(client.calls.single.query?['from'], '2026-09-14');
      expect(client.calls.single.query?['to'], '2026-11-15');
      await agenda.loadMore();
      expect(client.calls.last.query?['from'], '2026-07-14');
      expect(client.calls.last.query?['to'], '2026-09-14');
      final data = agenda.state.dataOrNull!;
      expect(data.items, hasLength(3));
      expect(data.from, DateTime(2026, 7, 14));
      expect(data.items.first.who, 'Mme Adjovi');
    });

    test('« voir plus loin » prolonge la fenêtre sans doublon', () async {
      final (:client, :server) = _setup();
      server.upcomingNext = apiFixture('agency/visits/window_upcoming');
      final agenda = VisitsAgendaViewModel(
        VisitsService(client),
        org,
        _clock,
        direction: AgendaDirection.upcoming,
      );
      await agenda.load();
      server.upcomingNext = apiFixture('agency/visits/window_upcoming_next');
      await agenda.loadMore();
      expect(client.calls.last.query?['from'], '2027-01-16');
      expect(client.calls.last.query?['to'], '2027-03-19');
      expect(agenda.state.dataOrNull!.items, hasLength(4));
    });

    test('filtrer par bien envoie le filtre au serveur', () async {
      final (:client, server: _) = _setup();
      final agenda = VisitsAgendaViewModel(
        VisitsService(client),
        org,
        _clock,
        direction: AgendaDirection.upcoming,
      );
      await agenda.load();
      await agenda.setProperty(
        '01a1ef81-4fa7-73e7-83f2-ee41e69f4bee',
        'Résidence Roy',
      );
      expect(
        client.calls.last.query?['property'],
        '01a1ef81-4fa7-73e7-83f2-ee41e69f4bee',
      );
      expect(agenda.propertyName, 'Résidence Roy');
    });

    test('une fenêtre refusée pour excès est coupée en deux', () async {
      final (:client, :server) = _setup();
      server.script['GET /planning/events'] = [
        VisitsApi.refusal('problem_too_wide', status: 422),
      ];
      final agenda = VisitsAgendaViewModel(
        VisitsService(client),
        org,
        _clock,
        direction: AgendaDirection.upcoming,
      );
      await agenda.load();
      final windows = [
        for (final call in client.calls)
          '${call.query?['from']}→${call.query?['to']}',
      ];
      expect(windows, hasLength(3));
      expect(windows[1], startsWith('2026-11-15→'));
      expect(windows[2], endsWith('→2027-01-16'));
    });

    test('une panne est affichée, pas avalée', () async {
      final (:client, :server) = _setup();
      server.script['GET /planning/events'] = [networkFailure()];
      final agenda = VisitsAgendaViewModel(
        VisitsService(client),
        org,
        _clock,
        direction: AgendaDirection.upcoming,
      );
      await agenda.load();
      expect(agenda.state, isA<Failed<VisitAgenda>>());
    });
  });

  group('fiche visite', () {
    VisitViewModel open(_Setup s) =>
        VisitViewModel(VisitsService(s.client), org, visitId);

    test('lit la fiche avec le libellé du lot et du bien', () async {
      final s = _setup();
      final viewModel = open(s);
      await viewModel.load();
      final detail = viewModel.state.dataOrNull!;
      expect(detail.event.status, VisitStatus.planned);
      expect(detail.place, 'Résidence Roy · A12');
    });

    test('confirmer envoie la version lue puis relit la fiche', () async {
      final s = _setup();
      final viewModel = open(s);
      await viewModel.load();
      s.server.event = apiFixture('agency/visits/event_confirmed');
      final result = await viewModel.confirm();
      expect(result, isA<Saved<void>>());
      final patch = s.server.writesTo('PATCH', s.server.eventPath).single;
      expect(patch.body, {'lock_version': 3, 'visit_status': 'confirmed'});
      expect(viewModel.state.dataOrNull!.event.status, VisitStatus.confirmed);
      expect(viewModel.state.dataOrNull!.event.lockVersion, 4);
    });

    test('le compte rendu porte le résultat, le texte et la version', () async {
      final s = _setup();
      final viewModel = open(s);
      await viewModel.load();
      s.server.event = apiFixture('agency/visits/event_done');
      await viewModel.report(VisitStatus.done, '  Très intéressée.  ');
      final patch = s.server.writesTo('PATCH', s.server.eventPath).single;
      expect(patch.body, {
        'lock_version': 3,
        'visit_status': 'done',
        'visit_report': 'Très intéressée.',
      });
      expect(viewModel.state.dataOrNull!.event.report, isNotNull);
    });

    test('un compte rendu vide est envoyé comme absent', () async {
      final s = _setup();
      final viewModel = open(s);
      await viewModel.load();
      await viewModel.report(VisitStatus.noShow, '   ');
      final patch = s.server.writesTo('PATCH', s.server.eventPath).single;
      expect((patch.body! as Map)['visit_report'], isNull);
      expect((patch.body! as Map)['visit_status'], 'no_show');
    });

    test('un 409 de version est expliqué et la fiche est relue', () async {
      final s = _setup();
      final viewModel = open(s);
      await viewModel.load();
      s.server.script['PATCH /planning/events/$visitId'] = [
        VisitsApi.refusal('problem_version_conflict', status: 409),
      ];
      s.server.event = apiFixture('agency/visits/event_confirmed');
      final result = await viewModel.confirm();
      expect(result, isA<SaveRefused<void>>());
      final refused = result as SaveRefused<void>;
      expect(refused.status, 409);
      expect(refused.message, contains('modifiée entre-temps'));
      expect(viewModel.state.dataOrNull!.event.lockVersion, 4);
      final reads = s.client.calls.where(
        (c) => c.method == 'GET' && c.path == s.server.eventPath,
      );
      expect(reads, hasLength(2));
    });

    test('annuler appelle la route d’annulation, sans version', () async {
      final s = _setup();
      final viewModel = open(s);
      await viewModel.load();
      s.server.event = apiFixture('agency/visits/event_cancelled');
      final result = await viewModel.cancel();
      expect(result, isA<Saved<void>>());
      final post = s.server
          .writesTo('POST', '${s.server.eventPath}/cancel')
          .single;
      expect(post.body, isNull);
      expect(viewModel.state.dataOrNull!.event.isCancelled, isTrue);
    });

    test('un rôle sans droit : refus 403 expliqué, rien n’est relu', () async {
      final s = _setup();
      final viewModel = open(s);
      await viewModel.load();
      s.server.script['PATCH /planning/events/$visitId'] = [
        VisitsApi.refusal('problem_role_forbidden', status: 403),
      ];
      final result = await viewModel.confirm();
      expect((result as SaveRefused<void>).status, 403);
      final reads = s.client.calls.where(
        (c) => c.method == 'GET' && c.path == s.server.eventPath,
      );
      expect(reads, hasLength(1));
    });

    test('une panne de libellé n’empêche pas d’ouvrir la fiche', () async {
      final s = _setup();
      s.server.script['GET /units/01a1ef81-5100-7000-8000-0000000000a1'] = [
        networkFailure(),
      ];
      final viewModel = open(s);
      await viewModel.load();
      final detail = viewModel.state.dataOrNull!;
      expect(detail.event.id, visitId);
      expect(detail.unitReference, isNull);
    });

    test('un second appui pendant une écriture est ignoré', () async {
      final s = _setup();
      final viewModel = open(s);
      await viewModel.load();
      final first = viewModel.confirm();
      final second = await viewModel.confirm();
      expect(second, isA<SaveIgnored<void>>());
      await first;
      expect(s.server.writesTo('PATCH', s.server.eventPath), hasLength(1));
    });
  });
}

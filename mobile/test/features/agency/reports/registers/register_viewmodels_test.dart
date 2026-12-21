import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/reports/models/register_contact.dart';
import 'package:eguardimmo/features/agency/reports/services/register_service.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/register_viewmodels.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';
import 'register_api.dart';

void main() {
  RegisterService service(FakeApiClient api) => RegisterService(api);

  test(
    'annuaire : première page demandée avec la taille de page du serveur',
    () async {
      final api = FakeApiClient(registersApi());
      final viewModel = RegisterContactsViewModel(service(api), agencyOrgId);
      await viewModel.load();
      expect(api.calls.single.path, '$registersBase/contacts');
      expect(api.calls.single.query, {'page': 1, 'per_page': 100});
      expect(viewModel.state.dataOrNull, hasLength(3));
      expect(viewModel.hasMore, isFalse);
      expect(viewModel.total, 3);
    },
  );

  test(
    'annuaire : la suite se charge à la demande et s’ajoute à la liste',
    () async {
      final first = withMeta(
        registersObject('contacts'),
        number: 1,
        last: 2,
        total: 5,
      );
      final second = withMeta(
        registersObject('contacts'),
        number: 2,
        last: 2,
        total: 5,
      );
      (second['data']! as List<Object?>).removeRange(1, 3);
      final api = FakeApiClient(
        (call) => call.query?['page'] == 2 ? second : first,
      );
      final viewModel = RegisterContactsViewModel(service(api), agencyOrgId);
      await viewModel.load();
      expect(viewModel.hasMore, isTrue);
      expect(viewModel.total, 5);

      await viewModel.loadMore();
      expect(api.calls.last.query?['page'], 2);
      expect(viewModel.state.dataOrNull, hasLength(4));
      expect(viewModel.hasMore, isFalse);

      await viewModel.loadMore();
      expect(api.calls, hasLength(2));
    },
  );

  test(
    'annuaire : échec de la page suivante, la liste chargée reste affichée',
    () async {
      final first = withMeta(
        registersObject('contacts'),
        number: 1,
        last: 2,
        total: 5,
      );
      var failing = true;
      final api = FakeApiClient(
        (call) => call.query?['page'] == 2
            ? (failing ? networkFailure() : registersObject('contacts'))
            : first,
      );
      final viewModel = RegisterContactsViewModel(service(api), agencyOrgId);
      await viewModel.load();
      await viewModel.loadMore();
      expect(viewModel.loadMoreError, contains('Connexion impossible'));
      expect(viewModel.state.dataOrNull, hasLength(3));
      expect(viewModel.hasMore, isTrue);

      failing = false;
      await viewModel.loadMore();
      expect(viewModel.loadMoreError, isNull);
      expect(viewModel.state.dataOrNull, hasLength(6));
    },
  );

  test(
    'annuaire : bascule sur les archivés, rechargement depuis la première page',
    () async {
      final api = FakeApiClient(registersApi());
      final viewModel = RegisterContactsViewModel(service(api), agencyOrgId);
      await viewModel.load();
      await viewModel.showArchived(archived: true);
      expect(api.calls.last.query, {
        'page': 1,
        'per_page': 100,
        'status': 'archived',
      });
      expect(viewModel.archived, isTrue);
    },
  );

  test(
    'assurances : toute la location demandée, synthèse sur sa route',
    () async {
      final api = FakeApiClient(registersApi());
      final viewModel = RegisterInsurancesViewModel(service(api), agencyOrgId);
      final summary = RegisterInsuranceSummaryViewModel(
        service(api),
        agencyOrgId,
      );
      await Future.wait([viewModel.load(), summary.load()]);
      expect(api.calls.first.query, {
        'page': 1,
        'per_page': 100,
        'view': 'all',
      });
      expect(api.calls.last.path, '$registersBase/insurances/summary');
      expect(summary.state.dataOrNull?.expiring, 1);
      expect(viewModel.state.dataOrNull, hasLength(3));
    },
  );

  test('préavis : tous les états demandés', () async {
    final api = FakeApiClient(registersApi());
    final viewModel = RegisterNoticesViewModel(service(api), agencyOrgId);
    await viewModel.load();
    expect(api.calls.single.path, '$registersBase/notices');
    expect(api.calls.single.query, {'page': 1, 'per_page': 100, 'view': 'all'});
    expect(viewModel.state.dataOrNull, hasLength(3));
  });

  test('documents : bibliothèque active puis archivée', () async {
    final api = FakeApiClient(registersApi());
    final viewModel = RegisterDocumentsViewModel(service(api), agencyOrgId);
    await viewModel.load();
    expect(api.calls.single.query, {'page': 1, 'per_page': 100});
    await viewModel.showArchived(archived: true);
    expect(api.calls.last.query, {
      'page': 1,
      'per_page': 100,
      'view': 'archived',
    });
  });

  test(
    '403 : message explicatif du registre, jamais « aucun résultat »',
    () async {
      final forbidden = apiProblem(
        'agency/problem_role_forbidden',
        status: 403,
      );
      final api = FakeApiClient(
        registersApi({'/insurances': forbidden, '/notices': forbidden}),
      );
      final insurances = RegisterInsurancesViewModel(service(api), agencyOrgId);
      final notices = RegisterNoticesViewModel(service(api), agencyOrgId);
      await insurances.load();
      await notices.load();
      final failure = insurances.state as Failed<List<Object?>>;
      expect(failure.message, contains('réservé aux propriétaires'));
      expect(
        failure.message,
        contains('Votre rôle ne permet pas cette action.'),
      );
      expect(
        (notices.state as Failed<List<Object?>>).message,
        contains('préavis'),
      );
      expect(insurances.state.dataOrNull, isNull);
    },
  );

  test(
    'segment d’organisation invalide : aucune requête, échec visible',
    () async {
      final api = FakeApiClient(registersApi());
      final viewModel = RegisterDocumentsViewModel(service(api), '../admin');
      await viewModel.load();
      expect(api.calls, isEmpty);
      expect(viewModel.state, isA<Failed<List<Object?>>>());
    },
  );

  test('réponse illisible : échec générique, pas de liste vide', () async {
    final api = FakeApiClient(
      registersApi({
        '/contacts': {'data': 'x'},
      }),
    );
    final viewModel = RegisterContactsViewModel(service(api), agencyOrgId);
    await viewModel.load();
    expect(viewModel.state, isA<Failed<List<RegisterContact>>>());
  });
}

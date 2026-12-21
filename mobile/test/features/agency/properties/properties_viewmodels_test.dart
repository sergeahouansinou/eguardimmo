import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/properties/models/drafts.dart';
import 'package:eguardimmo/features/agency/properties/models/property.dart';
import 'package:eguardimmo/features/agency/properties/models/property_address.dart';
import 'package:eguardimmo/features/agency/properties/services/catalog_service.dart';
import 'package:eguardimmo/features/agency/properties/services/properties_service.dart';
import 'package:eguardimmo/features/agency/properties/services/units_service.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/properties_list_viewmodel.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/property_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/property_viewmodel.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/unit_list_viewmodel.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/write_guard.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'properties_api.dart';

(FakeApiClient, PropertiesApi) _server() {
  final server = PropertiesApi();
  return (FakeApiClient(server.call), server);
}

Object _refusal(String name, int status) =>
    apiProblem('agency/properties/$name', status: status);

List<RecordedCall> _writes(FakeApiClient api) =>
    api.calls.where((c) => c.method != 'GET').toList();

String get _org => agencyOrgId;

void main() {
  group('listes', () {
    test('biens : status=all, trois biens lus', () async {
      final (api, _) = _server();
      final viewModel = PropertiesListViewModel(PropertiesService(api), _org);
      await viewModel.load();
      final listing = viewModel.state.dataOrNull!;
      expect(listing.items, hasLength(3));
      expect(listing.truncated, isFalse);
      expect(api.calls.single.query?['status'], 'all');
    });

    test('lots : occupation seulement pour les lots non archivés', () async {
      final (api, _) = _server();
      final viewModel = UnitListViewModel(UnitsService(api), _org);
      await viewModel.load();
      final list = viewModel.state.dataOrNull!;
      final occupancyCall = api.calls.singleWhere(
        (c) => c.path.endsWith('/leases/occupancy'),
      );
      expect(occupancyCall.query?['units[]'], isNot(contains(unitA0)));
      expect(occupancyCall.query?['units[]'], hasLength(4));
      final byReference = {for (final r in list.rows) r.unit.reference: r};
      expect(byReference['A-1']!.isOccupied, isTrue);
      expect(byReference['A-2']!.occupancy?.vacant, isTrue);
      expect(byReference['A-0']!.occupancy, isNull);
      expect(list.covers[propertyRoy]?.photoId, photo1);
      expect(list.occupancyNotice, isNull);
    });

    test(
      'lots : occupation en panne, la liste reste affichée avec un avis',
      () async {
        final (api, server) = _server();
        server.script['GET /leases/occupancy'] = [networkFailure()];
        final viewModel = UnitListViewModel(UnitsService(api), _org);
        await viewModel.load();
        final list = viewModel.state.dataOrNull!;
        expect(list.rows, hasLength(5));
        expect(list.rows.every((r) => r.occupancy == null), isTrue);
        expect(list.occupancyNotice, contains('Occupation indisponible'));
      },
    );

    test('lots d’un bien : filtre par bien', () async {
      final (api, _) = _server();
      final viewModel = UnitListViewModel(
        UnitsService(api),
        _org,
        propertyId: propertyRoy,
      );
      await viewModel.load();
      expect(api.calls.first.query?['property'], propertyRoy);
      expect(viewModel.state.dataOrNull!.rows, hasLength(4));
    });

    test('panne de la liste : état d’échec, pas de liste vide', () async {
      final (api, server) = _server();
      server.script['GET /properties'] = [networkFailure()];
      final viewModel = PropertiesListViewModel(PropertiesService(api), _org);
      await viewModel.load();
      expect(viewModel.state, isA<Failed<Object?>>());
    });
  });

  group('fiche bien', () {
    test('archivage refusé : lots actifs expliqués, fiche rechargée', () async {
      final (api, server) = _server();
      server.script['POST /properties/$propertyRoy/archive'] = [
        _refusal('problem_property_has_active_units', 409),
      ];
      final viewModel = PropertyViewModel(
        PropertiesService(api),
        CatalogService(api),
        _org,
        propertyRoy,
      );
      await viewModel.load();
      final outcome = await viewModel.archive();
      expect(outcome, isA<WriteRejected>());
      expect((outcome as WriteRejected).message, contains('Archivez d’abord'));
      expect(outcome.isConflict, isTrue);
      final reads = api.calls.where(
        (c) => c.method == 'GET' && c.path.endsWith('/properties/$propertyRoy'),
      );
      expect(reads, hasLength(2));
    });

    test('fiche : champs personnalisés lisibles', () async {
      final (api, _) = _server();
      final viewModel = PropertyViewModel(
        PropertiesService(api),
        CatalogService(api),
        _org,
        propertyRoy,
      );
      await viewModel.load();
      final fields = viewModel.state.dataOrNull!.fields;
      expect(fields.map((f) => (f.label, f.text)), [
        ('Référence du syndic', 'SY-204'),
        ('Nombre d’étages', '5'),
      ]);
    });

    test('ajout d’un contact : corps minimal, liste relue', () async {
      final (api, _) = _server();
      final viewModel = PropertyContactsViewModel(
        PropertiesService(api),
        _org,
        propertyRoy,
      );
      await viewModel.load();
      final outcome = await viewModel.add(partyId: partyAwa, unitId: unitA1);
      expect(outcome, isA<WriteSaved>());
      final post = _writes(api).single;
      expect(post.path, '/org/$_org/properties/$propertyRoy/contacts');
      expect((post.body! as Map)['party_id'], partyAwa);
      expect((post.body! as Map)['unit_id'], unitA1);
    });
  });

  group('formulaire bien', () {
    const address = PropertyAddress(
      line1: '12 rue des Lilas',
      postalCode: '69003',
      city: 'Lyon',
      country: 'FR',
    );
    const draft = PropertyDraft(
      name: 'Résidence Roy',
      type: PropertyType.building,
      address: address,
      customFields: {'floors_count': 5},
      tagIds: [],
    );

    test('création : identifiant renvoyé, aucune version envoyée', () async {
      final (api, _) = _server();
      final viewModel = PropertyFormViewModel(
        PropertiesService(api),
        CatalogService(api),
        _org,
      );
      await viewModel.load();
      final id = await viewModel.submit(draft);
      expect(id, propertyVilla);
      final post = _writes(api).single;
      expect(post.method, 'POST');
      expect((post.body! as Map).containsKey('lock_version'), isFalse);
    });

    test('modification : la version lue est renvoyée', () async {
      final (api, _) = _server();
      final viewModel = PropertyFormViewModel(
        PropertiesService(api),
        CatalogService(api),
        _org,
        propertyId: propertyRoy,
      );
      await viewModel.load();
      await viewModel.submit(draft);
      final patch = _writes(api).single;
      expect(patch.method, 'PATCH');
      expect((patch.body! as Map)['lock_version'], 3);
    });

    test('422 : erreurs rangées par clé de champ', () async {
      final (api, server) = _server();
      server.script['POST /properties'] = [
        _refusal('problem_validation_address', 422),
      ];
      final viewModel = PropertyFormViewModel(
        PropertiesService(api),
        CatalogService(api),
        _org,
      );
      await viewModel.load();
      expect(await viewModel.submit(draft), isNull);
      expect(viewModel.errors.of('address.city'), 'La ville est invalide.');
      expect(
        viewModel.errors.of('custom_fields.syndic_ref'),
        'Valeur refusée.',
      );
      expect(viewModel.conflict, isFalse);
    });

    test('409 de version : conflit signalé sans recharger seul', () async {
      final (api, server) = _server();
      server.script['PATCH /properties/$propertyRoy'] = [
        _refusal('problem_property_version_conflict', 409),
      ];
      final viewModel = PropertyFormViewModel(
        PropertiesService(api),
        CatalogService(api),
        _org,
        propertyId: propertyRoy,
      );
      await viewModel.load();
      final readsBefore = api.calls.where((c) => c.method == 'GET').length;
      expect(await viewModel.submit(draft), isNull);
      expect(viewModel.conflict, isTrue);
      expect(viewModel.error, contains('Rechargez'));
      expect(api.calls.where((c) => c.method == 'GET').length, readsBefore);
      await viewModel.reloadAfterConflict();
      expect(viewModel.conflict, isFalse);
      expect(viewModel.error, isNull);
    });
  });
}

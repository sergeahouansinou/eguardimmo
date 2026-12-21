import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/properties/models/drafts.dart';
import 'package:eguardimmo/features/agency/properties/models/ownership.dart';
import 'package:eguardimmo/features/agency/properties/services/catalog_service.dart';
import 'package:eguardimmo/features/agency/properties/services/ownerships_service.dart';
import 'package:eguardimmo/features/agency/properties/services/units_service.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/unit_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/unit_viewmodel.dart';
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
  group('fiche lot et formulaire lot', () {
    UnitDraft unitDraft({String reference = 'A-9'}) => UnitDraft(
      propertyId: propertyRoy,
      unitTypeTermId: '01a1ef81-4fac-7000-8000-000000000001',
      reference: reference,
      floor: 2,
      surfaceHundredths: 6850,
      characteristics: const {'rooms': 3},
      customFields: const {},
      tagIds: const [],
    );

    test('formulaire : types, champs et étiquettes chargés', () async {
      final (api, _) = _server();
      final viewModel = UnitFormViewModel(
        UnitsService(api),
        CatalogService(api),
        _org,
      );
      await viewModel.load();
      final data = viewModel.state.dataOrNull!;
      expect(data.types.map((t) => t.label), contains('Appartement'));
      expect(data.fields.single.key, 'orientation');
      expect(data.tags, hasLength(2));
      expect(data.currency, 'XOF');
    });

    test('référence déjà prise : message sous le champ référence', () async {
      final (api, server) = _server();
      server.script['POST /units'] = [
        _refusal('problem_unit_reference_taken', 409),
      ];
      final viewModel = UnitFormViewModel(
        UnitsService(api),
        CatalogService(api),
        _org,
      );
      await viewModel.load();
      expect(await viewModel.submit(unitDraft()), isNull);
      expect(viewModel.errors.of('reference'), contains('déjà utilisée'));
      expect(viewModel.error, isNull);
      final body = _writes(api).single.body! as Map;
      expect(body['surface_hundredths'], 6850);
      expect(body['unit_type_term_id'], isNotNull);
    });

    test('422 sur une caractéristique : clé pointée conservée', () async {
      final (api, server) = _server();
      server.script['POST /units'] = [
        _refusal('problem_validation_characteristics', 422),
      ];
      final viewModel = UnitFormViewModel(
        UnitsService(api),
        CatalogService(api),
        _org,
      );
      await viewModel.load();
      await viewModel.submit(unitDraft());
      expect(
        viewModel.errors.of('characteristics.rooms'),
        contains('trop élevé'),
      );
    });

    test(
      'modification : version du lot et parent inchangé non renvoyé',
      () async {
        final (api, _) = _server();
        final viewModel = UnitFormViewModel(
          UnitsService(api),
          CatalogService(api),
          _org,
          unitId: unitA1,
        );
        await viewModel.load();
        expect(viewModel.state, isA<Loaded<UnitFormData>>());
        final detail = viewModel.state.dataOrNull!.detail!;
        final saved = await viewModel.submit(
          UnitDraft(
            propertyId: detail.summary.propertyId,
            unitTypeTermId: detail.summary.type.id,
            reference: 'A-1',
            characteristics: const {},
            customFields: const {},
            tagIds: const [],
          ),
        );
        expect(saved?.id, unitA1);
        final body = _writes(api).single.body! as Map;
        expect(body['lock_version'], 4);
        expect(body.containsKey('parent_unit_id'), isFalse);
        expect(body.containsKey('unit_type_term_id'), isFalse);
      },
    );

    test('archivage : annexes actives expliquées', () async {
      final (api, server) = _server();
      server.script['POST /units/$unitA1/archive'] = [
        _refusal('problem_unit_has_active_annexes', 409),
      ];
      final viewModel = UnitViewModel(
        UnitsService(api),
        CatalogService(api),
        _org,
        unitA1,
      );
      await viewModel.load();
      final page = viewModel.state.dataOrNull!;
      expect(page.occupancy?.label, 'Loué');
      final outcome = await viewModel.archive() as WriteRejected;
      expect(outcome.message, contains('annexes actives'));
    });

    test('propriétaires : noms résolus, part en points de base', () async {
      final (api, _) = _server();
      final viewModel = OwnershipsViewModel(
        OwnershipsService(api),
        _org,
        unitA1,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.rows.single.partyName, 'Awa Diallo');
      await viewModel.add(
        partyId: partyAwa,
        shareBp: 5000,
        nature: OwnershipNature.full,
        validFrom: DateTime(2026, 12, 21),
      );
      final body = _writes(api).single.body! as Map;
      expect(body['share_bp'], 5000);
      expect(body['valid_from'], '2026-12-21');
      expect(body['valid_to'], isNull);
    });

    test('propriétaires : part dépassée expliquée', () async {
      final (api, server) = _server();
      server.script['POST /units/$unitA1/ownerships'] = [
        _refusal('problem_ownership_share_exceeded', 409),
      ];
      final viewModel = OwnershipsViewModel(
        OwnershipsService(api),
        _org,
        unitA1,
      );
      await viewModel.load();
      final outcome = await viewModel.add(
        partyId: partyAwa,
        shareBp: 6000,
        nature: OwnershipNature.full,
        validFrom: DateTime(2026, 12, 21),
      ) as WriteRejected;
      expect(outcome.message, contains('dépasseraient 100 %'));
    });

    test('propriétaires : nom illisible, avis et ligne conservée', () async {
      final (api, server) = _server();
      server.script['GET /parties/$partyAwa'] = [networkFailure()];
      final viewModel = OwnershipsViewModel(
        OwnershipsService(api),
        _org,
        unitA1,
      );
      await viewModel.load();
      final page = viewModel.state.dataOrNull!;
      expect(page.rows.single.partyName, isNull);
      expect(page.namesNotice, isNotNull);
    });
  });
}

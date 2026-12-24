import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/phone_launcher.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/utils/amount_input.dart';
import 'package:eguardimmo/features/agency/equipment/services/equipment_service.dart';
import 'package:eguardimmo/features/agency/maintenance/models/emergency_draft.dart';
import 'package:eguardimmo/features/agency/maintenance/models/form_references.dart';
import 'package:eguardimmo/features/agency/maintenance/models/maintenance_new.dart';
import 'package:eguardimmo/features/agency/maintenance/services/maintenance_catalog_service.dart';
import 'package:eguardimmo/features/agency/maintenance/services/maintenance_references_service.dart';
import 'package:eguardimmo/features/agency/maintenance/viewmodels/emergency_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/maintenance/viewmodels/emergency_viewmodel.dart';
import 'package:eguardimmo/features/agency/maintenance/viewmodels/maintenance_new_viewmodel.dart';
import 'package:eguardimmo/features/agency/maintenance_plans/services/maintenance_plans_service.dart';
import 'package:eguardimmo/features/agency/models/agency_intervention.dart';
import 'package:eguardimmo/features/agency/models/intervention_commands.dart';
import 'package:eguardimmo/features/agency/planning/services/planning_lookup_service.dart';
import 'package:eguardimmo/features/agency/services/agency_maintenance_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/maintenance_api.dart';

void main() {
  group('création d’une intervention', () {
    const command = NewIntervention(
      natureTermId: natureId,
      title: 'Fuite sous l’évier',
      description: 'Eau au sol depuis hier',
      unitId: unitId,
      priority: InterventionPriority.low,
      reportedUrgency: ReportedUrgency.soon,
      room: 'Cuisine',
    );

    test(
      'corps exact, clé d’idempotence en en-tête, id de la fiche créée',
      () async {
        final server = MaintenanceApi();
        final api = FakeApiClient(server.call);
        final detail = await AgencyMaintenanceService(api)
            .create(agencyOrgId, command, idempotencyKey: 'cle-de-test');
        final post = api.calls.single;
        expect(post.path, '/org/$agencyOrgId/interventions');
        expect(post.body, {
          'nature_term_id': natureId,
          'title': 'Fuite sous l’évier',
          'description': 'Eau au sol depuis hier',
          'unit_id': unitId,
          'room': 'Cuisine',
          'priority': 'low',
          'reported_urgency': 'soon',
        });
        expect(post.headers?['Idempotency-Key'], 'cle-de-test');
        expect(detail.id, interventionIdOf(interventionResponse('reported')));
      },
    );

    test('équipement et échéance : envoyés quand ils sont renseignés', () {
      final dated = NewIntervention(
        natureTermId: natureId,
        title: 'Entretien',
        description: 'Contrôle annuel',
        unitId: unitId,
        equipmentId: 'equipement',
        dueOn: DateTime(2026, 11, 30),
      );
      expect(dated.toJson(), containsPair('equipment_id', 'equipement'));
      expect(dated.toJson(), containsPair('due_on', '2026-11-30'));
      expect(command.toJson().containsKey('equipment_id'), isFalse);
      expect(command.toJson().containsKey('due_on'), isFalse);
      expect(dated.fingerprint, isNot(command.fingerprint));
    });

    test(
      'panne réseau : la reprise rejoue la même clé, pas de doublon',
      () async {
        final server = MaintenanceApi()
          ..failures.add((
            route: '/interventions',
            error: problem(503, 'unavailable', 'Service indisponible.'),
          ));
        final api = FakeApiClient(server.call);
        final model = _newModel(api);
        expect(await model.submit(), isA<WriteRefused>());
        expect(await model.submit(), isA<WriteDone>());
        final keys = [
          for (final call in api.calls) call.headers?['Idempotency-Key'],
        ];
        expect(keys, hasLength(2));
        expect(keys.first, keys.last);
      },
    );

    test('refus 422 : erreurs de champ du serveur conservées', () async {
      final server = MaintenanceApi()
        ..failures.add((
          route: '/interventions',
          error: problem(
            422,
            'validation_failed',
            'Données invalides.',
            fieldErrors: {
              'title': ['Le titre est trop court.'],
            },
          ),
        ));
      final api = FakeApiClient(server.call);
      final result = await _newModel(api).submit() as WriteRefused;
      expect(result.status, 422);
      expect(result.fieldErrors['title'], ['Le titre est trop court.']);
    });

    test('formulaire incomplet : aucune écriture, erreurs de champ', () async {
      final api = FakeApiClient(MaintenanceApi().call);
      final model = MaintenanceNewViewModel(
        MaintenanceCatalogService(api),
        MaintenanceReferencesService(api),
        PlanningLookupService(api),
        EquipmentService(api),
        MaintenancePlansService(api),
        AgencyMaintenanceService(api),
        AppClock(read: () => DateTime(2026, 11, 25)),
        agencyOrgId,
      );
      expect(await model.submit(), isNull);
      expect(model.unitError, 'Lot requis');
      expect(model.natureError, 'Nature requise');
      expect(model.fieldError(NewField.title), 'Au moins 3 caractères');
      expect(api.calls, isEmpty);
    });

    test('parties communes : bail ou mandat, jamais le lot', () {
      const common = NewIntervention(
        natureTermId: natureId,
        title: 'Hall',
        description: 'Ampoule grillée',
        leaseId: 'bail',
        commonArea: true,
      );
      expect(common.toJson()['common_area'], true);
      expect(common.toJson()['lease_id'], 'bail');
      expect(common.toJson().containsKey('unit_id'), isFalse);
    });

    test('jour saisi : JJ/MM/AAAA strict, dates impossibles refusées', () {
      expect(DayInput.parse('30/11/2026'), DateTime(2026, 11, 30));
      expect(DayInput.parse('31/11/2026'), isNull);
      expect(DayInput.parse('2026-11-30'), isNull);
      expect(DayInput.parse('1/1/2026'), isNull);
      expect(DayInput.parse(''), isNull);
    });
  });

  group('urgence', () {
    const draft = EmergencyDraft(
      natureTermId: natureId,
      title: 'Dégât des eaux',
      description: 'Plafond qui coule',
      reason: 'Risque électrique',
      unitId: unitId,
      estimatedAmount: 45000,
      supplier: EmergencySupplier(
        partyId: supplierPartyId,
        name: 'Plomberie Sow',
      ),
    );

    List<String> posts(FakeApiClient api) => [
      for (final call in api.calls)
        if (call.method == 'POST') call.path.split('/').last,
    ];

    test('quatre écritures dans l’ordre, avec les bons corps', () async {
      final server = MaintenanceApi();
      final api = FakeApiClient(server.call);
      final model = EmergencyViewModel(
        AgencyMaintenanceService(api),
        agencyOrgId,
      );
      await model.run(draft);
      expect(model.completed, isTrue);
      expect(model.failure, isNull);
      expect(posts(api), ['interventions', 'qualify', 'assign', 'engage']);
      final bodies = {
        for (final call in api.calls)
          if (call.method == 'POST') call.path.split('/').last: call.body,
      };
      expect(bodies['interventions'], containsPair('priority', 'urgent'));
      expect(
        bodies['interventions'],
        containsPair('reported_urgency', 'urgent'),
      );
      expect(bodies['qualify'], containsPair('priority', 'urgent'));
      expect(bodies['qualify'], containsPair('estimated_amount', 45000));
      expect(
        bodies['assign'],
        containsPair('supplier_party_id', supplierPartyId),
      );
      expect(bodies['engage'], containsPair('basis', 'emergency'));
      expect(bodies['engage'], containsPair('reason', 'Risque électrique'));
    });

    test('sans prestataire : l’étape d’assignation est sautée', () async {
      final server = MaintenanceApi();
      final api = FakeApiClient(server.call);
      final model = EmergencyViewModel(
        AgencyMaintenanceService(api),
        agencyOrgId,
      );
      await model.run(
        const EmergencyDraft(
          natureTermId: natureId,
          title: 'Dégât des eaux',
          description: 'Plafond qui coule',
          reason: 'Risque électrique',
          unitId: unitId,
        ),
      );
      expect(posts(api), ['interventions', 'qualify', 'engage']);
      expect(model.completed, isTrue);
    });

    test(
      'échec à l’engagement : reprise sans recréer ni requalifier',
      () async {
        final server = MaintenanceApi()
          ..failures.add((
            route: '/engage',
            error: problem(
              422,
              'intervention_emergency_not_allowed',
              'Estimation supérieure au plafond d’urgence.',
            ),
          ));
        final api = FakeApiClient(server.call);
        final model = EmergencyViewModel(
          AgencyMaintenanceService(api),
          agencyOrgId,
        );
        await model.run(draft);
        expect(model.completed, isFalse);
        expect(model.failure, 'Estimation supérieure au plafond d’urgence.');
        expect(model.statusOf(EmergencyStep.engage), StepStatus.failed);
        expect(model.statusOf(EmergencyStep.create), StepStatus.done);

        await model.run(draft);
        expect(model.completed, isTrue);
        expect(posts(api), [
          'interventions',
          'qualify',
          'assign',
          'engage',
          'engage',
        ]);
      },
    );

    test(
      'formulaire : natures, prestataires actifs et devise du serveur',
      () async {
        final api = FakeApiClient((call) {
          final rest = call.path.replaceFirst('/org/$agencyOrgId', '');
          if (call.path == '/org/$agencyOrgId') {
            return apiFixture('agency/maintenance/organization');
          }
          return switch (rest) {
            '/catalog/vocabularies/intervention_nature/terms' => apiFixture(
              'agency/maintenance/natures',
            ),
            '/suppliers' => apiFixture('agency/maintenance/suppliers_active'),
            '/interventions/context' => apiFixture(
              'agency/maintenance/context',
            ),
            _ => null,
          };
        });
        final model = EmergencyFormViewModel(
          MaintenanceCatalogService(api),
          agencyOrgId,
        );
        await model.load();
        final references = model.state.dataOrNull!;
        expect(references.currency, 'EUR');
        expect(references.natures.single.label, 'Plomberie');
        expect(references.suppliers.single.name, '[TEST] Plomberie D');
        expect(
          api.calls.firstWhere((c) => c.path.endsWith('/suppliers')).query,
          containsPair('status', 'active'),
        );

        await model.selectUnit(unitId);
        expect(model.context?.leaseId, '01a24d16-88da-72a2-89dd-24d63e1a7378');
        expect(model.context?.tenants.single.name, 'Camille Hernandez');
      },
    );
  });

  group('saisies', () {
    test('montant : unités mineures sans flottant, décimales de la devise', () {
      expect(AmountInput.parseMinor('1 250,50', 'EUR'), 125050);
      expect(AmountInput.parseMinor('450', 'EUR'), 45000);
      expect(AmountInput.parseMinor('450', 'XOF'), 450);
      expect(AmountInput.parseMinor('450,5', 'XOF'), isNull);
      expect(AmountInput.parseMinor('12,345', 'EUR'), isNull);
      expect(AmountInput.parseMinor('abc', 'EUR'), isNull);
      expect(AmountInput.parseMinor('-5', 'EUR'), isNull);
      expect(AmountInput.editable(125050, 'EUR'), '1250,50');
      expect(AmountInput.editable(450, 'XOF'), '450');
    });

    test('numéro : seuls chiffres et « + » initial sont composés', () {
      expect(PhoneLauncher.normalize('+33 6 12 34 56 78'), '+33612345678');
      expect(PhoneLauncher.normalize('06.12.34.56.78'), '0612345678');
      expect(PhoneLauncher.normalize('12'), isNull);
      expect(PhoneLauncher.normalize(''), isNull);
    });
  });
}

String interventionIdOf(Map<String, Object?> fiche) =>
    (fiche['data']! as Map<String, Object?>)['id']! as String;

MaintenanceNewViewModel _newModel(FakeApiClient api) {
  final model = MaintenanceNewViewModel(
    MaintenanceCatalogService(api),
    MaintenanceReferencesService(api),
    PlanningLookupService(api),
    EquipmentService(api),
    MaintenancePlansService(api),
    AgencyMaintenanceService(api),
    AppClock(read: () => DateTime(2026, 11, 25)),
    agencyOrgId,
  );
  final unit = UnitOption.fromJson(
    ((apiObject('agency/maintenance/units')['data']! as List<Object?>).first!
        as Map<String, Object?>),
  );
  final nature = NatureTerm.fromJson(
    ((apiObject('agency/maintenance/natures')['data']! as List<Object?>).first!
        as Map<String, Object?>),
  );
  model
    ..selectUnit(unit)
    ..selectNature(nature)
    ..setText(NewField.title, 'Fuite sous l’évier')
    ..setText(NewField.description, 'Eau au sol depuis hier');
  return model;
}

import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/leads/models/agency_lead.dart';
import 'package:eguardimmo/features/agency/leads/services/agency_leads_service.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_availability.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_create_form.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_enums.dart';
import 'package:eguardimmo/features/agency/leases/services/leases_service.dart';
import 'package:eguardimmo/features/agency/leases/viewmodels/lease_create_viewmodel.dart';
import 'package:eguardimmo/features/agency/shared/lookup_models.dart';
import 'package:eguardimmo/features/agency/shared/lookup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';

const unit = UnitOption(
  id: unitId,
  reference: 'A12',
  propertyId: '01a1ef81-c400-7000-8000-0000000000d1',
  propertyName: 'Résidence Les Tilleuls',
  typeLabel: 'Appartement',
);
const tenant = PartyOption(
  id: '01a1ef81-c500-7000-8000-0000000000e1',
  name: 'Awa Diallo',
  kind: 'person',
);
const coTenant = PartyOption(
  id: '01a1ef81-c500-7000-8000-0000000000e2',
  name: 'Koffi Mensah',
  kind: 'person',
);
const guarantor = PartyOption(
  id: '01a1ef81-c500-7000-8000-0000000000e3',
  name: 'Mamadou Diallo',
  kind: 'person',
);

({FakeApiClient client, LeasesApi server}) _setup() {
  final server = LeasesApi()..page = apiEmptyPage();
  return (client: FakeApiClient(server.call), server: server);
}

LeaseCreateViewModel _vm(FakeApiClient client, {UnitOption? initialUnit}) =>
    LeaseCreateViewModel(
      LeasesService(client),
      AgencyLeadsService(client),
      LookupService(client),
      AppClock(read: () => DateTime(2026, 11, 20)),
      agencyOrgId,
      initialUnit: initialUnit,
    );

Future<LeaseCreateViewModel> _loaded(
  FakeApiClient client, {
  UnitOption? initialUnit = unit,
}) async {
  final viewModel = _vm(client, initialUnit: initialUnit);
  await viewModel.load();
  return viewModel;
}

void _fill(LeaseCreateViewModel viewModel) => viewModel.edit(
  (form) => form
    ..tenant = tenant
    ..rent = '850',
);

Future<void> _toSummary(LeaseCreateViewModel viewModel) async {
  for (var i = 0; i < 3; i++) {
    viewModel.next();
  }
  await pumpEventQueue();
}

String? _check(LeaseCreateViewModel viewModel, String label) {
  final check = viewModel.form
      .checks(viewModel.availability)
      .firstWhere((c) => c.label == label);
  return check.state.name;
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('chargement et régimes', () {
    test(
      'le lot de départ charge ses régimes et préchoisit le premier',
      () async {
        final (:client, server: _) = _setup();
        final viewModel = await _loaded(client);
        expect(viewModel.regimes.map((r) => r.key), [
          'fr.residential.unfurnished',
          'fr.residential.furnished',
          'fr.residential.mobility',
          'fr.common_law',
        ]);
        expect(viewModel.form.regime?.key, 'fr.residential.unfurnished');
        expect(viewModel.form.duration, '36');
        expect(viewModel.form.startsOn, DateTime(2026, 12));
        expect(viewModel.form.dueDay, '5');
        expect(viewModel.form.payment, PaymentMethod.directDebit);
        expect(
          client.calls.firstWhere((c) => c.path.endsWith('/regimes')).query,
          {'unit': unitId},
        );
      },
    );

    test('sans lot, aucun régime n’est demandé', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client, initialUnit: null);
      expect(viewModel.regimes, isEmpty);
      expect(client.calls.where((c) => c.path.endsWith('/regimes')), isEmpty);
    });

    test('choisir un type de bail applique ses durées par défaut', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      viewModel.chooseRegime(viewModel.regimes[1]);
      expect(viewModel.form.duration, '12');
      expect(viewModel.form.regime?.key, 'fr.residential.furnished');
      viewModel.chooseRegime(viewModel.regimes[2]);
      expect(viewModel.form.duration, '10');
      expect(viewModel.form.tacit, isFalse);
      expect(viewModel.form.tacitLocked, isTrue);
    });

    test('changer de lot recharge les régimes du nouveau lot', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client, initialUnit: null);
      await viewModel.chooseUnit(unit);
      expect(viewModel.form.unit?.id, unitId);
      expect(viewModel.regimes, hasLength(4));
      expect(viewModel.form.regime, isNotNull);
    });

    test('pays sans régime : message dédié et poursuite impossible', () async {
      final (:client, :server) = _setup();
      server.script['GET /leases/regimes'] = [
        LeasesApi.refusal('problem_jurisdiction', status: 422),
      ];
      final viewModel = await _loaded(client);
      expect(viewModel.jurisdictionUnsupported, isTrue);
      expect(viewModel.regimes, isEmpty);
      viewModel.next();
      expect(viewModel.step, 0);
      expect(
        viewModel.error,
        'Aucun régime de bail n’est disponible pour le pays de ce lot.',
      );
    });

    test(
      'une panne des régimes n’est pas présentée comme un pays vide',
      () async {
        final (:client, :server) = _setup();
        server.script['GET /leases/regimes'] = [networkFailure()];
        final viewModel = await _loaded(client);
        expect(viewModel.jurisdictionUnsupported, isFalse);
        expect(viewModel.regimesError, isNotNull);
        await viewModel.reloadRegimes();
        expect(viewModel.regimesError, isNull);
        expect(viewModel.regimes, hasLength(4));
      },
    );

    test(
      'sans composante « Loyer » au catalogue, le chargement échoue',
      () async {
        final (:client, :server) = _setup();
        server.script['GET /catalog/vocabularies/lease_component/terms'] = [
          {
            'data': <Object?>[],
            'meta': {'next_cursor': null},
          },
        ];
        final viewModel = await _loaded(client);
        expect(viewModel.state.dataOrNull, isNull);
      },
    );
  });

  group('validations par étape', () {
    test('sans logement : message exact et pas d’avance', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client, initialUnit: null);
      viewModel.next();
      expect(viewModel.step, 0);
      expect(
        viewModel.error,
        'Veuillez sélectionner le logement concerné par ce bail.',
      );
    });

    test('sans locataire : message exact', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      viewModel.next();
      expect(viewModel.step, 1);
      viewModel.next();
      expect(viewModel.step, 1);
      expect(viewModel.error, 'Veuillez sélectionner un locataire.');
    });

    test('un garant sans plafond est refusé', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      viewModel
        ..next()
        ..edit(
          (form) => form
            ..tenant = tenant
            ..guarantor = guarantor,
        )
        ..next();
      expect(viewModel.step, 1);
      expect(
        viewModel.error,
        'Veuillez renseigner le plafond de garantie du garant.',
      );
    });

    test('conditions : l’ordre des messages suit la maquette', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      viewModel
        ..next()
        ..edit((form) => form.tenant = tenant)
        ..next();
      expect(viewModel.step, 2);
      viewModel.next();
      expect(viewModel.error, 'Veuillez renseigner le montant du loyer.');
      viewModel.edit((form) => form.rent = '850');
      viewModel.edit((form) => form.duration = '');
      viewModel.next();
      expect(viewModel.error, 'Veuillez renseigner la durée du bail.');
      viewModel.edit((form) => form.duration = '36');
      viewModel.edit((form) => form.deposit = '900');
      viewModel.next();
      expect(
        viewModel.error,
        'Dépôt maximal : 1 mois de loyer hors charges (850,00\u00a0€).',
      );
      viewModel.edit((form) => form.deposit = '850');
      viewModel.edit((form) => form.dueDay = '30');
      viewModel.next();
      expect(viewModel.error, 'Le jour d’échéance doit être entre 1 et 28.');
      viewModel.edit((form) => form.dueDay = '28');
      viewModel.next();
      expect(viewModel.step, 3);
      expect(viewModel.error, isNull);
    });

    test('la durée respecte les bornes du type de bail', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      viewModel
        ..next()
        ..edit((form) => form.tenant = tenant)
        ..next()
        ..edit((form) => form.rent = '850')
        ..edit((form) => form.duration = '12')
        ..next();
      expect(viewModel.error, 'Durée minimale pour ce type de bail : 36 mois.');
      viewModel.chooseRegime(viewModel.regimes[2]);
      viewModel
        ..edit((form) => form.duration = '11')
        ..next();
      expect(
        viewModel.error,
        'Durée admise pour ce type de bail : de 1 à 10 mois.',
      );
    });

    test('le bail mobilité n’autorise aucun dépôt', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      viewModel.chooseRegime(viewModel.regimes[2]);
      viewModel
        ..next()
        ..edit((form) => form.tenant = tenant)
        ..next()
        ..edit((form) => form.rent = '600')
        ..edit((form) => form.deposit = '600')
        ..next();
      expect(viewModel.error, 'Aucun dépôt autorisé pour le bail mobilité.');
      expect(viewModel.form.depositCapText, 'Dépôt interdit pour ce régime');
    });

    test('le plafond du dépôt suit le type de bail', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      viewModel.edit((form) => form.rent = '1 000');
      expect(viewModel.form.depositCapText, 'Plafond : 1\u202f000,00\u00a0€');
      viewModel.chooseRegime(viewModel.regimes[1]);
      expect(viewModel.form.depositCapText, 'Plafond : 2\u202f000,00\u00a0€');
      viewModel.chooseRegime(viewModel.regimes[3]);
      expect(viewModel.form.depositCapText, 'Aucun plafond légal');
      viewModel.edit((form) => form.deposit = '9 999');
      expect(viewModel.form.depositError, isNull);
    });

    test('un montant illisible est signalé, pas ignoré', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      viewModel
        ..next()
        ..edit((form) => form.tenant = tenant)
        ..next()
        ..edit((form) => form.rent = '85,123')
        ..next();
      expect(
        viewModel.error,
        'Saisissez un montant valide (au plus 2 décimales).',
      );
    });
  });

  group('contrôles de création', () {
    test('logement libre : contrôle vert et création possible', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      _fill(viewModel);
      await _toSummary(viewModel);
      expect(viewModel.step, 3);
      expect(viewModel.availability.phase, AvailabilityPhase.free);
      for (final check in viewModel.form.checks(viewModel.availability)) {
        expect(check.state, CheckState.ok, reason: check.label);
      }
    });

    test(
      'logement occupé sur la période : contrôle rouge et création bloquée',
      () async {
        final (:client, :server) = _setup();
        server.page = apiFixture('agency/leases/lease_page');
        final viewModel = await _loaded(client);
        _fill(viewModel);
        await _toSummary(viewModel);
        expect(viewModel.availability.isBusy, isTrue);
        expect(
          _check(viewModel, 'Logement libre sur toute la période du bail'),
          'ko',
        );
        final result = await viewModel.submit();
        expect(result, isA<WriteRefused>());
        expect(viewModel.error, LeaseCreateForm.checksFailed);
        expect(server.writes, isEmpty);
      },
    );

    test(
      'un bail qui finit la veille de la prise d’effet ne gêne pas',
      () async {
        final (:client, :server) = _setup();
        server.page = apiFixture('agency/leases/lease_page');
        final viewModel = await _loaded(client);
        _fill(viewModel);
        viewModel.edit((form) => form.startsOn = DateTime(2029));
        await _toSummary(viewModel);
        expect(viewModel.availability.phase, AvailabilityPhase.busy);
        viewModel.edit((form) => form.startsOn = DateTime(2030, 2));
        await viewModel.checkAvailability();
        expect(viewModel.availability.phase, AvailabilityPhase.free);
      },
    );

    test('lecture impossible : non vérifiable, sans blocage', () async {
      final (:client, :server) = _setup();
      server.script['GET /leases'] = [networkFailure()];
      final viewModel = await _loaded(client);
      _fill(viewModel);
      await _toSummary(viewModel);
      expect(viewModel.availability.phase, AvailabilityPhase.unknown);
      expect(
        _check(viewModel, 'Logement libre sur toute la période du bail'),
        'pending',
      );
      final result = await viewModel.submit();
      expect(result, isA<WriteDone>());
    });

    test('un bail brouillon n’occupe pas le lot', () async {
      final (:client, :server) = _setup();
      server.page = {
        'data': [
          for (final lease
              in ((apiObject('agency/leases/lease_page'))['data']!
                  as List<Object?>))
            if ((lease! as Map<String, Object?>)['status'] == 'draft') lease,
        ],
        'meta': {'has_more': false, 'next_cursor': null},
      };
      final viewModel = await _loaded(client);
      _fill(viewModel);
      await _toSummary(viewModel);
      expect(viewModel.availability.phase, AvailabilityPhase.free);
    });
  });

  group('création', () {
    test('envoie le corps complet et mémorise la référence', () async {
      final (:client, :server) = _setup();
      final viewModel = await _loaded(client);
      viewModel.edit(
        (form) => form
          ..tenant = tenant
          ..coTenants = [coTenant]
          ..guarantor = guarantor
          ..guaranteeLimit = '7 200'
          ..rent = '850'
          ..charges = '60,50'
          ..deposit = '850'
          ..note = '  Clés à remettre  '
          ..billing = BillingTiming.arrears
          ..periodicity = Periodicity.quarterly
          ..payment = PaymentMethod.transfer
          ..tacit = false
          ..dueDay = '10',
      );
      await _toSummary(viewModel);
      final result = await viewModel.submit();
      expect(result, isA<WriteDone>());
      expect(viewModel.created?.id, createdLeaseId);
      expect(viewModel.created?.reference, 'BAIL-2026-0009');
      final call = server.writes.single;
      expect(call.method, 'POST');
      expect(call.path, '/org/$agencyOrgId/leases');
      final body = call.body! as Map<String, Object?>;
      expect(body['regime_key'], 'fr.residential.unfurnished');
      expect(body['jurisdiction'], 'FR');
      expect(body['starts_on'], '2026-12-01');
      expect(body['duration_months'], 36);
      expect(body['tacit_renewal'], false);
      expect(body['due_day'], 10);
      expect(body['periodicity'], 'quarterly');
      expect(body['billing_timing'], 'arrears');
      expect(body['payment_method'], 'transfer');
      expect(body['note'], 'Clés à remettre');
      expect(body['units'], [
        {'unit_id': unitId, 'is_main': true},
      ]);
      expect(body['parties'], [
        {'party_id': tenant.id, 'role': 'tenant', 'joint_liability': true},
        {'party_id': coTenant.id, 'role': 'tenant', 'joint_liability': true},
        {
          'party_id': guarantor.id,
          'role': 'guarantor',
          'joint_liability': false,
          'guarantees_party_id': tenant.id,
          'guarantee_limit_amount': 720000,
          'guarantee_ends_on': null,
        },
      ]);
      expect(body['terms'], [
        {
          'component_term_id': rentComponentId,
          'amount': 85000,
          'vat_bp': 0,
          'indexed': false,
        },
        {
          'component_term_id': '01a1ef81-c800-7000-8000-000000000002',
          'amount': 6050,
          'vat_bp': 0,
          'indexed': false,
        },
        {
          'component_term_id': '01a1ef81-c800-7000-8000-000000000003',
          'amount': 85000,
          'vat_bp': 0,
          'indexed': false,
        },
      ]);
      expect(body.containsKey('lock_version'), isFalse);
    });

    test('sans charges ni dépôt, seul le loyer part', () async {
      final (:client, :server) = _setup();
      final viewModel = await _loaded(client);
      _fill(viewModel);
      await _toSummary(viewModel);
      await viewModel.submit();
      final body = server.writes.single.body! as Map<String, Object?>;
      expect((body['terms']! as List<Object?>), hasLength(1));
      expect((body['parties']! as List<Object?>), hasLength(1));
    });

    test('le récapitulatif reprend les saisies', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      viewModel.edit(
        (form) => form
          ..tenant = tenant
          ..coTenants = [coTenant]
          ..rent = '650'
          ..charges = '60',
      );
      await _toSummary(viewModel);
      expect(viewModel.form.summary(), [
        ('Type de bail', 'Logement vide'),
        ('Logement', 'Appartement A12 · Résidence Les Tilleuls'),
        ('Locataire', 'Awa Diallo + 1'),
        ('Prise d’effet', '1 déc. 2026'),
        ('Durée', '36 mois'),
        ('Loyer + charges', '650,00\u00a0€ + 60,00\u00a0€'),
        ('Dépôt de garantie', '0,00\u00a0€'),
        ('Échéance', 'Le 5 · mensuelle'),
      ]);
    });

    test('un 422 affiche l’erreur serveur et ramène à son étape', () async {
      final (:client, :server) = _setup();
      server.script['POST /leases'] = [
        LeasesApi.refusal('problem_validation', status: 422),
      ];
      final viewModel = await _loaded(client);
      _fill(viewModel);
      await _toSummary(viewModel);
      final result = await viewModel.submit();
      expect(result, isA<WriteRefused>());
      expect(viewModel.error, 'La date de début est invalide.');
      expect(viewModel.step, 2);
      expect(viewModel.created, isNull);
    });

    test('un double appui n’envoie qu’un bail', () async {
      final (:client, :server) = _setup();
      final viewModel = await _loaded(client);
      _fill(viewModel);
      await _toSummary(viewModel);
      final first = viewModel.submit();
      final second = viewModel.submit();
      expect(await second, isA<WriteIgnored>());
      expect(await first, isA<WriteDone>());
      expect(server.writes, hasLength(1));
    });

    test('un échec réseau invite à relire la liste', () async {
      final (:client, :server) = _setup();
      server.script['POST /leases'] = [networkFailure()];
      final viewModel = await _loaded(client);
      _fill(viewModel);
      await _toSummary(viewModel);
      final result = await viewModel.submit();
      expect((result as WriteRefused).message, contains('liste'));
    });

    test('revenir en arrière puis changer de lot garde le locataire', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      _fill(viewModel);
      viewModel
        ..next()
        ..back();
      expect(viewModel.step, 0);
      await viewModel.chooseUnit(
        const UnitOption(
          id: '01a1ef81-c300-7000-8000-0000000000c2',
          reference: 'B07',
          propertyId: '01a1ef81-c400-7000-8000-0000000000d1',
          propertyName: 'Résidence Les Tilleuls',
        ),
      );
      expect(viewModel.form.tenant?.id, tenant.id);
      expect(viewModel.form.unit?.reference, 'B07');
    });
  });

  group('remplir plus vite', () {
    test(
      '« Bail vide type » réinitialise les conditions et s’annule',
      () async {
        final (:client, server: _) = _setup();
        final viewModel = await _loaded(client);
        viewModel.edit(
          (form) => form
            ..tenant = tenant
            ..rent = '900'
            ..charges = '70'
            ..deposit = '900'
            ..dueDay = '12'
            ..periodicity = Periodicity.annual
            ..payment = PaymentMethod.cash
            ..note = 'Une note',
        );
        viewModel.applyTemplate();
        expect(viewModel.quickMessage, 'Modèle de l’agence appliqué.');
        expect(viewModel.form.rent, '');
        expect(viewModel.form.charges, '');
        expect(viewModel.form.deposit, '');
        expect(viewModel.form.note, '');
        expect(viewModel.form.dueDay, '5');
        expect(viewModel.form.periodicity, Periodicity.monthly);
        expect(viewModel.form.payment, PaymentMethod.directDebit);
        expect(viewModel.form.tenant?.id, tenant.id);
        expect(viewModel.form.unit?.id, unitId);
        viewModel.undoQuick();
        expect(viewModel.quickMessage, isNull);
        expect(viewModel.form.rent, '900');
        expect(viewModel.form.dueDay, '12');
        expect(viewModel.form.payment, PaymentMethod.cash);
        expect(viewModel.form.note, 'Une note');
      },
    );

    test(
      '« Dernier bail du lot » reprend les conditions du bail le plus récent',
      () async {
        final (:client, :server) = _setup();
        server.page = apiFixture('agency/leases/lease_page');
        server.pageNext = apiEmptyPage();
        server.script['GET /leases/01a1ef81-c100-7000-8000-0000000000a3'] = [
          apiFixture('agency/leases/lease_signed'),
        ];
        final viewModel = await _loaded(client);
        await viewModel.applyLastLease();
        expect(viewModel.error, isNull);
        expect(
          viewModel.quickMessage,
          'Conditions du bail précédent reprises.',
        );
        expect(
          client.calls.where(
            (c) => c.path.endsWith('/leases') && c.query?['unit'] != null,
          ),
          isNotEmpty,
        );
        final form = viewModel.form;
        expect(form.tenant?.name, 'Awa Diallo');
        expect(form.coTenants.map((p) => p.name), ['Koffi Mensah']);
        expect(form.rent, '850,00');
        expect(form.charges, '50,00');
        expect(form.deposit, '850,00');
        expect(form.dueDay, '5');
        expect(form.payment, PaymentMethod.transfer);
        expect(form.duration, '36');
        viewModel.undoQuick();
        expect(viewModel.form.tenant, isNull);
        expect(viewModel.form.rent, '');
      },
    );

    test('« Dernier bail du lot » exige un logement', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client, initialUnit: null);
      await viewModel.applyLastLease();
      expect(viewModel.error, LeaseCreateForm.unitMissing);
      expect(viewModel.quickMessage, isNull);
    });

    test('« Dernier bail du lot » sans bail précédent le dit', () async {
      final (:client, server: _) = _setup();
      final viewModel = await _loaded(client);
      await viewModel.applyLastLease();
      expect(viewModel.error, LeaseCreateViewModel.noPreviousLease);
    });

    test(
      '« Depuis un lead » reprend le contact retrouvé et le loyer mensuel',
      () async {
        final (:client, :server) = _setup();
        final viewModel = await _loaded(client);
        final lead = AgencyLead.fromJson(_monthlyLead('Awa Diallo'));
        await viewModel.applyLead(lead);
        expect(viewModel.error, isNull);
        expect(viewModel.form.tenant?.id, tenant.id);
        expect(viewModel.form.rent, '650,00');
        expect(viewModel.quickMessage, 'Locataire et loyer repris du lead.');
        expect(server.writes, isEmpty);
        viewModel.undoQuick();
        expect(viewModel.form.tenant, isNull);
        expect(viewModel.form.rent, '');
      },
    );

    test(
      '« Depuis un lead » sans contact ni prix mensuel ne reprend rien',
      () async {
        final (:client, server: _) = _setup();
        final viewModel = await _loaded(client);
        final lead = AgencyLead.fromJson(
          _monthlyLead('Inconnu Total', price: false),
        );
        await viewModel.applyLead(lead);
        expect(viewModel.error, LeaseCreateViewModel.nothingFromLead);
        expect(viewModel.quickMessage, isNull);
      },
    );
  });
}

Map<String, Object?> _monthlyLead(String name, {bool price = true}) {
  final rows = (apiObject('agency/leads/list')['data']! as List<Object?>);
  final base = Map<String, Object?>.from(rows.first! as Map<String, Object?>);
  final listing =
      Map<String, Object?>.from(base['listing']! as Map<String, Object?>)
        ..['price_unit'] = 'month'
        ..['price'] = price ? {'amount': 65000, 'currency': 'EUR'} : null;
  return base
    ..['listing'] = listing
    ..['requester'] = {'display_name': name, 'email': null, 'phone': null};
}

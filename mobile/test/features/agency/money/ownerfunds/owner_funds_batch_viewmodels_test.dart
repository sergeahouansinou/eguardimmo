import 'dart:async';

import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/models/commands.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/owner_funds_reporting_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/payout_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/viewmodels/batch_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/viewmodels/payouts_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'owner_funds_fixtures.dart';

import 'owner_funds_vm_support.dart';

void main() {
  group('reversements à préparer', () {
    test('sélection initiale : seuls les comptes reversibles', () async {
      final s = open(OwnerFundsApi());
      final model = PayoutsViewModel(
        s.payouts,
        s.reporting,
        agencyOrgId,
        clock: () => clock,
      );
      await model.load();
      expect(model.selected, {mandantId});
      expect(model.state.dataOrNull!.names.of(mandantId), 'Claire Martin');
      model.toggle(mandantId);
      expect(model.picked, isEmpty);
    });

    test('vue du mois indisponible : aperçu affiché, panne signalée', () async {
      final server = OwnerFundsApi();
      final api = FakeApiClient((call) {
        if (call.path.endsWith('/reporting/funds/payouts')) {
          return networkFailure();
        }
        return server.call(call);
      });
      final model = PayoutsViewModel(
        PayoutService(api),
        OwnerFundsReportingService(api),
        agencyOrgId,
        clock: () => clock,
      );
      await model.load();
      final data = model.state.dataOrNull!;
      expect(data.overview.error, isNotNull);
      expect(data.preview.accounts, hasLength(2));
      expect(data.names.of(mandantId), 'Claire Martin');
    });

    test('génération du lot : une écriture, double envoi ignoré', () async {
      final gate = Completer<void>();
      final server = OwnerFundsApi();
      final api = FakeApiClient((call) {
        if (call.method == 'POST') {
          return gate.future.then((_) => {'data': batchJson()});
        }
        return server.call(call);
      });
      final model = PayoutsViewModel(
        PayoutService(api),
        OwnerFundsReportingService(api),
        agencyOrgId,
        clock: () => clock,
      );
      await model.load();
      final first = model.createBatch();
      final second = await model.createBatch();
      expect(second, isA<WriteIgnored>());
      gate.complete();
      expect(await first, isA<WriteDone>());
      expect(posts(api), hasLength(1));
      expect(model.created!.id, batchId);
      expect(posts(api).single.body, {
        'mandant_ids': [mandantId],
      });
    });

    test('sans sélection : rien n’est envoyé', () async {
      final s = open(OwnerFundsApi());
      final model = PayoutsViewModel(
        s.payouts,
        s.reporting,
        agencyOrgId,
        clock: () => clock,
      );
      await model.load();
      model.selectAll(false);
      expect(await model.createBatch(), isA<WriteIgnored>());
      expect(posts(s.api), isEmpty);
    });

    test('panne réseau : échec affiché, pas d’aperçu vide', () async {
      final api = FakeApiClient((_) => networkFailure());
      final model = PayoutsViewModel(
        PayoutService(api),
        OwnerFundsReportingService(api),
        agencyOrgId,
      );
      await model.load();
      expect(model.state, isA<Failed<dynamic>>());
    });
  });

  group('fiche du lot', () {
    test('noms par l’éclairage du lot', () async {
      final model = batchModel(OwnerFundsApi());
      await model.load();
      final view = model.state.dataOrNull!;
      expect(view.nameOf(view.batch.items!.first), 'Claire Martin');
    });

    test(
      'éclairage indisponible : noms par l’annuaire, panne signalée',
      () async {
        final server = OwnerFundsApi();
        final api = FakeApiClient((call) {
          if (call.path.contains('/reporting/funds/payouts/batches/')) {
            return networkFailure();
          }
          return server.call(call);
        });
        final model = BatchViewModel(
          PayoutService(api),
          OwnerFundsReportingService(api),
          agencyOrgId,
          batchId,
        );
        await model.load();
        final view = model.state.dataOrNull!;
        expect(view.context.error, isNotNull);
        expect(view.nameOf(view.batch.items!.first), 'Claire Martin');
      },
    );

    test('exclure une ligne : écriture puis relecture du lot', () async {
      final server = OwnerFundsApi()..onWrite = (_) => {'data': batchJson()};
      final s = open(server);
      final model = BatchViewModel(
        s.payouts,
        s.reporting,
        agencyOrgId,
        batchId,
      );
      await model.load();
      final item = model.state.dataOrNull!.batch.items!.first;
      final result = await model.toggle(item, include: false);
      expect(result, isA<WriteDone>());
      expect(
        posts(s.api).single.path,
        '$fundsBase/batches/$batchId/items/$itemId/exclude',
      );
    });

    test('validation : preuve d’identité refusée, rien d’envoyé', () async {
      final server = OwnerFundsApi();
      final s = open(server);
      final model = BatchViewModel(
        s.payouts,
        s.reporting,
        agencyOrgId,
        batchId,
      );
      await model.load();
      expect(await model.validate(declined), isA<WriteIgnored>());
      expect(posts(s.api), isEmpty);
    });

    test('validation nominale : clé et version du lot', () async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => {'data': batchJson(status: 'validated')};
      final s = open(server);
      final model = BatchViewModel(
        s.payouts,
        s.reporting,
        agencyOrgId,
        batchId,
      );
      await model.load();
      expect(await model.validate(direct), isA<WriteDone>());
      final post = posts(s.api).single;
      expect(post.path, '$fundsBase/batches/$batchId/validate');
      expect(post.body, {'lock_version': 3});
      expect(post.headers!['Idempotency-Key'], hasLength(greaterThan(7)));
    });

    test('2FA manquante : message clair, lot inchangé', () async {
      final server = OwnerFundsApi()..onWrite = (_) => twoFactorRequired();
      final s = open(server);
      final model = BatchViewModel(
        s.payouts,
        s.reporting,
        agencyOrgId,
        batchId,
      );
      await model.load();
      final result = await model.validate(direct);
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).status, 403);
      expect(result.message, contains('double authentification'));
    });

    test('même demande après panne réseau : même clé d’idempotence', () async {
      var attempts = 0;
      final server = OwnerFundsApi()
        ..onWrite = (_) => ++attempts == 1
            ? networkFailure()
            : {'data': batchJson(status: 'validated')};
      final s = open(server);
      final model = BatchViewModel(
        s.payouts,
        s.reporting,
        agencyOrgId,
        batchId,
      );
      await model.load();
      expect(await model.validate(direct), isA<WriteRefused>());
      expect(await model.validate(direct), isA<WriteDone>());
      final keys = [
        for (final c in posts(s.api)) c.headers!['Idempotency-Key'],
      ];
      expect(keys, hasLength(2));
      expect(keys.first, keys.last);
    });

    test('exécution refusée pour changement de compte : mémorisée', () async {
      final server = OwnerFundsApi()
        ..batch = batchJson(
          status: 'validated',
          items: [itemJson(status: 'pending')],
        )
        ..onWrite = (_) => problem(
          422,
          'payout_account_changed',
          'Le compte a changé.',
          fieldErrors: {
            'acknowledge_account_change': ['Reconnaissez le changement.'],
          },
        );
      final s = open(server);
      final model = BatchViewModel(
        s.payouts,
        s.reporting,
        agencyOrgId,
        batchId,
      );
      await model.load();
      final item = model.state.dataOrNull!.batch.items!.single;
      expect(model.accountChangedFor(item.id), isFalse);
      final result = await model.execute(
        item,
        ExecuteCommand(
          executedOn: DateTime(2026, 12, 18),
          reference: '',
          acknowledgeAccountChange: false,
        ),
        direct,
      );
      expect(result, isA<WriteRefused>());
      expect(
        (result as WriteRefused).fieldErrors['acknowledge_account_change'],
        isNotEmpty,
      );
      expect(model.accountChangedFor(item.id), isTrue);
    });

    test('conflit de version 409 : lot relu', () async {
      final server = OwnerFundsApi()
        ..onWrite = (_) => problem(409, 'stale_version', 'Lot modifié.');
      final s = open(server);
      final model = BatchViewModel(
        s.payouts,
        s.reporting,
        agencyOrgId,
        batchId,
      );
      await model.load();
      final before = s.api.calls.where((c) => c.method == 'GET').length;
      expect(await model.validate(direct), isA<WriteRefused>());
      expect(
        s.api.calls.where((c) => c.method == 'GET').length,
        greaterThan(before),
      );
    });

    test(
      'export : fichier remis au partage, aucune écriture serveur',
      () async {
        final s = open(OwnerFundsApi());
        final model = BatchViewModel(
          s.payouts,
          s.reporting,
          agencyOrgId,
          batchId,
        );
        await model.load();
        var delivered = 0;
        final result = await model.export(direct, (file) async {
          expect(file.bytes, isNotEmpty);
          delivered++;
        });
        expect(result, isA<WriteDone>());
        expect(delivered, 1);
        expect(posts(s.api), isEmpty);
      },
    );

    test('lot introuvable : échec affiché', () async {
      final api = FakeApiClient(
        (_) => problem(404, 'not_found', 'Lot introuvable.'),
      );
      final model = BatchViewModel(
        PayoutService(api),
        OwnerFundsReportingService(api),
        agencyOrgId,
        batchId,
      );
      await model.load();
      expect(model.state, isA<Failed<dynamic>>());
    });
  });
}

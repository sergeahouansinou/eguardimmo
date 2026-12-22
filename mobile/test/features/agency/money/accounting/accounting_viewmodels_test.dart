import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/ledger_refs.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/accounting_service.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/lease_accounting_service.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/ledger_matching_service.dart';
import 'package:eguardimmo/features/agency/money/accounting/viewmodels/accounting_loader.dart';
import 'package:eguardimmo/features/agency/money/accounting/viewmodels/entries_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/accounting/viewmodels/lease_statement_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/accounting/viewmodels/ledger_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/accounting/viewmodels/lines_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/accounting/viewmodels/party_picker_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/accounting/viewmodels/periods_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/accounting/viewmodels/trial_balance_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'accounting_fixtures.dart';

DateTime _clock() => DateTime(2026, 12, 21, 10);

LinesViewModel _lines(FakeApiClient api) => LinesViewModel(
  AccountingService(api),
  LedgerMatchingService(api),
  agencyOrgId,
  'EUR',
);

void main() {
  group('grand livre', () {
    LedgerViewModel create(FakeApiClient api) =>
        LedgerViewModel(AccountingService(api), agencyOrgId, clock: _clock);

    test(
      'compte des créances locataires, période de l’année en cours',
      () async {
        final api = FakeApiClient(AccountingApi().call);
        final viewModel = create(api);
        await viewModel.load();
        final data = viewModel.state.dataOrNull!;
        expect(data.currency, 'EUR');
        expect(data.account?.id, receivableId);
        expect(data.rows, hasLength(4));
        final ledgerCall = api.calls.firstWhere(
          (c) => c.path == '$base/ledger',
        );
        expect(ledgerCall.query?['from'], '2026-01-01');
        expect(ledgerCall.query?['to'], '2026-12-21');
        expect(ledgerCall.query?['account'], receivableId);
        expect(ledgerCall.query?.containsKey('party'), isFalse);
        expect(api.calls.where((c) => c.path == '$base/ledger'), hasLength(1));
      },
    );

    test(
      'vue : plus récentes d’abord, frais inclus, totaux des lignes',
      () async {
        final viewModel = create(FakeApiClient(AccountingApi().call));
        await viewModel.load();
        final view = viewModel.view!;
        expect(view.rows.map((row) => row.line.id), [
          lineC,
          lineB,
          lineD,
          lineA,
        ]);
        expect(view.debit.minor, 124500);
        expect(view.credit.minor, 35000);
        expect(view.balance.minor, 89500);
      },
    );

    test(
      'inverser le tri et exclure les frais ne rappellent pas le serveur',
      () async {
        final api = FakeApiClient(AccountingApi().call);
        final viewModel = create(api);
        await viewModel.load();
        final calls = api.calls.length;
        viewModel.toggleOrder();
        expect(viewModel.view!.rows.map((row) => row.line.id), [
          lineA,
          lineD,
          lineB,
          lineC,
        ]);
        await viewModel.apply(viewModel.options.copyWith(fees: false));
        final view = viewModel.view!;
        expect(view.rows.map((row) => row.line.id), [lineA, lineD, lineB]);
        expect(view.debit.minor, 120000);
        expect(view.balance.minor, 85000);
        expect(
          view.rows.last.line.balance.minor,
          35000,
          reason: 'le solde est celui du serveur, jamais recalculé',
        );
        expect(api.calls.length, calls);
      },
    );

    test('période et locataire sont envoyés au serveur', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = create(api);
      await viewModel.load();
      await viewModel.apply(
        viewModel.options.copyWith(
          from: DateTime(2026, 11),
          to: DateTime(2026, 12, 15),
        ),
      );
      expect(api.calls.last.query?['from'], '2026-11-01');
      expect(api.calls.last.query?['to'], '2026-12-15');
      await viewModel.selectParty(const PartyRef(partyId, 'Camille Hernandez'));
      expect(api.calls.last.query?['party'], partyId);
      expect(viewModel.view!.rows, hasLength(3));
      await viewModel.selectParty(null);
      expect(viewModel.view!.rows, hasLength(4));
    });

    test('charges : second relevé sur le compte des charges', () async {
      final api = FakeApiClient((AccountingApi()..withExpenses = true).call);
      final viewModel = create(api);
      await viewModel.load();
      await viewModel.apply(viewModel.options.copyWith(charges: true));
      final ledgerCalls = api.calls
          .where((c) => c.path == '$base/ledger')
          .toList();
      expect(ledgerCalls.last.query?['account'], expensesId);
      expect(
        ledgerCalls[ledgerCalls.length - 2].query?['account'],
        receivableId,
      );
      final view = viewModel.view!;
      expect(view.rows.first.line.id, lineE);
      expect(view.rows.first.who, 'Charges générales');
      expect(view.debit.minor, 172500);
    });

    test('charges : jamais demandées quand un locataire est choisi', () async {
      final api = FakeApiClient((AccountingApi()..withExpenses = true).call);
      final viewModel = create(api);
      await viewModel.load();
      await viewModel.selectParty(const PartyRef(partyId, 'Camille Hernandez'));
      await viewModel.apply(viewModel.options.copyWith(charges: true));
      expect(
        api.calls.where(
          (c) => c.path == '$base/ledger' && c.query?['account'] == expensesId,
        ),
        isEmpty,
      );
    });

    test('compte demandé par l’adresse', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = LedgerViewModel(
        AccountingService(api),
        agencyOrgId,
        clock: _clock,
        account: bankId,
        currency: 'EUR',
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull?.account?.id, bankId);
      expect(
        api.calls.firstWhere((c) => c.path == '$base/ledger').query?['account'],
        bankId,
      );
    });

    test('aucune écriture : état vide, aucune devise devinée', () async {
      final server = AccountingApi()..noAccounts = true;
      final viewModel = LedgerViewModel(
        AccountingService(FakeApiClient(server.call)),
        agencyOrgId,
        clock: _clock,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Loaded<dynamic>>());
      expect(viewModel.state.dataOrNull?.currency, isNull);
      expect(viewModel.view, isNull);
    });

    test('403 : message de rôle clair, jamais un renvoi au site', () async {
      final server = AccountingApi()
        ..failure = problem(403, 'role_forbidden', 'Interdit');
      final viewModel = LedgerViewModel(
        AccountingService(FakeApiClient(server.call)),
        agencyOrgId,
      );
      await viewModel.load();
      final failed = viewModel.state as Failed<dynamic>;
      expect(failed.message, AccountingLoader.forbidden);
    });

    test('panne réseau : échec affiché, jamais un grand livre vide', () async {
      final viewModel = LedgerViewModel(
        AccountingService(FakeApiClient((call) => networkFailure())),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Failed<dynamic>>());
    });
  });

  group('balance', () {
    test('lignes de la devise et totaux du serveur', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = TrialBalanceViewModel(
        AccountingService(api),
        agencyOrgId,
        clock: _clock,
      );
      await viewModel.load();
      final data = viewModel.state.dataOrNull!;
      expect(data.rows, hasLength(2));
      expect(data.totalDebit?.minor, 105000 + 70000);
      expect(api.calls.single.query, {
        'as_of': '2026-12-21',
        'from': '2026-01-01',
      });
    });

    test('nouvelle période : demande envoyée au serveur', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = TrialBalanceViewModel(
        AccountingService(api),
        agencyOrgId,
        clock: _clock,
      );
      await viewModel.load();
      await viewModel.setPeriod(DateTime(2026, 3), DateTime(2026, 3, 31));
      expect(api.calls.last.query, {
        'as_of': '2026-03-31',
        'from': '2026-03-01',
      });
    });
  });

  group('écritures', () {
    test(
      'page suivante ajoutée, échec de page conservé avec reprise',
      () async {
        var withNext = true;
        var failNext = true;
        final api = FakeApiClient((call) {
          if (call.query?['cursor'] == 'p2') {
            if (failNext) {
              failNext = false;
              return networkFailure();
            }
            return entriesBody();
          }
          return entriesBody(next: withNext ? 'p2' : null);
        });
        final viewModel = EntriesViewModel(AccountingService(api), agencyOrgId);
        await viewModel.load();
        expect(viewModel.hasMore, isTrue);
        await viewModel.loadMore();
        expect(viewModel.moreFailure, isNotNull);
        expect(viewModel.state.dataOrNull, hasLength(1));
        withNext = false;
        await viewModel.loadMore();
        expect(viewModel.moreFailure, isNull);
        expect(viewModel.state.dataOrNull, hasLength(2));
        expect(viewModel.hasMore, isFalse);
      },
    );

    test('filtre de journal envoyé au serveur', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = EntriesViewModel(AccountingService(api), agencyOrgId);
      await viewModel.filter(journal: 'bank', from: DateTime(2026));
      expect(api.calls.single.query?['journal'], 'bank');
      expect(api.calls.single.query?['from'], '2026-01-01');
    });
  });

  group('lettrage', () {
    test('lignes lettrées non sélectionnables, sélection et totaux', () async {
      final viewModel = _lines(FakeApiClient(AccountingApi().call));
      await viewModel.load();
      final lines = viewModel.state.dataOrNull!.lines;
      viewModel
        ..toggle(lines[0])
        ..toggle(lines[1])
        ..toggle(lines[2]);
      expect(viewModel.selectedIds, {lineA, lineB});
      expect(viewModel.selection.count, 2);
      expect(viewModel.selection.debit?.minor, 70000);
      expect(viewModel.selection.credit?.minor, 70000);
    });

    test('nominal : POST trié avec clé d’idempotence puis relecture', () async {
      final server = AccountingApi();
      final api = FakeApiClient(server.call);
      final viewModel = _lines(api);
      await viewModel.load();
      final lines = viewModel.state.dataOrNull!.lines;
      viewModel
        ..toggle(lines[1])
        ..toggle(lines[0]);
      final result = await viewModel.match();
      expect(result, isA<WriteDone>());
      final posts = api.calls.where((c) => c.method == 'POST').toList();
      expect(posts, hasLength(1));
      expect(posts.single.body, {
        'line_ids': [lineA, lineB],
      });
      expect(posts.single.headers?['Idempotency-Key'], isNotEmpty);
      expect(api.calls.last.path, '$base/lines');
      expect(viewModel.selectedIds, isEmpty);
    });

    test('moins de deux lignes : rien n’est envoyé', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = _lines(api);
      await viewModel.load();
      viewModel.toggle(viewModel.state.dataOrNull!.lines.first);
      expect(await viewModel.match(), isA<WriteIgnored>());
      expect(api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    test('double soumission : une seule demande part', () async {
      final server = AccountingApi();
      var posts = 0;
      final api = FakeApiClient((call) {
        if (call.method == 'POST') posts++;
        return server.call(call);
      });
      final viewModel = _lines(api);
      await viewModel.load();
      final lines = viewModel.state.dataOrNull!.lines;
      viewModel
        ..toggle(lines[0])
        ..toggle(lines[1]);
      final first = viewModel.match();
      final second = await viewModel.match();
      expect(second, isA<WriteIgnored>());
      expect(await first, isA<WriteDone>());
      expect(posts, 1);
    });

    test('refus 422 : message du serveur, sélection conservée', () async {
      final server = AccountingApi();
      final api = FakeApiClient((call) {
        if (call.method == 'POST') {
          return problem(
            422,
            'ledger_match_unbalanced',
            'Les lignes ne s’équilibrent pas.',
            fieldErrors: {
              'line_ids': ['Les montants ne s’équilibrent pas.'],
            },
          );
        }
        return server.call(call);
      });
      final viewModel = _lines(api);
      await viewModel.load();
      final lines = viewModel.state.dataOrNull!.lines;
      viewModel
        ..toggle(lines[0])
        ..toggle(lines[1]);
      final result = await viewModel.match();
      expect(result, isA<WriteRefused>());
      final refused = result as WriteRefused;
      expect(refused.status, 422);
      expect(refused.fieldErrors['line_ids'], isNotEmpty);
      expect(viewModel.selectedIds, {lineA, lineB});
    });

    test('délettrage : DELETE puis relecture des lignes', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = _lines(api);
      await viewModel.load();
      final result = await viewModel.unmatch(matchId);
      expect(result, isA<WriteDone>());
      expect(
        api.calls.map((c) => '${c.method} ${c.path}'),
        contains('DELETE $base/ledger/matches/$matchId'),
      );
      expect(api.calls.last.path, '$base/lines');
    });

    test('filtres : nouvelle requête serveur et page suivante', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = _lines(api);
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.hasMore, isFalse);
      await viewModel.loadMore();
      expect(api.calls, hasLength(1));
    });
  });

  group('autres écrans', () {
    test('tiers : la recherche relance le serveur une seule fois', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = PartyPickerViewModel(
        AccountingService(api),
        agencyOrgId,
        receivableId,
        'EUR',
      );
      await viewModel.load();
      await viewModel.search('cam');
      await viewModel.search(' cam ');
      expect(api.calls, hasLength(2));
      expect(api.calls.last.query?['q'], 'cam');
    });

    test('périodes : plus récente d’abord', () async {
      final viewModel = PeriodsViewModel(
        AccountingService(FakeApiClient(AccountingApi().call)),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull?.single.month, 10);
    });

    test('situation du bail : filtres puis page suivante', () async {
      final api = FakeApiClient(AccountingApi().call);
      final viewModel = LeaseStatementViewModel(
        LeaseAccountingService(api),
        agencyOrgId,
        leaseId,
        'EUR',
        clock: _clock,
      );
      await viewModel.load();
      expect(viewModel.hasMore, isFalse);
      expect(api.calls.single.query?['from'], '2026-01-01');
      await viewModel.apply(
        from: DateTime(2026, 6),
        to: DateTime(2026, 6, 30),
        query: 'loyer',
      );
      expect(api.calls.last.query?['from'], '2026-06-01');
      expect(api.calls.last.query?['q'], 'loyer');
    });
  });
}

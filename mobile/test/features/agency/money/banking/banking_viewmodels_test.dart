import 'dart:async';
import 'dart:typed_data';

import 'package:eguardimmo/core/reauth/reauth_guard.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_account.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_enums.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_line.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_rule.dart';
import 'package:eguardimmo/features/agency/money/banking/models/line_filter.dart';
import 'package:eguardimmo/features/agency/money/banking/online/models/online_payment.dart';
import 'package:eguardimmo/features/agency/money/banking/online/services/online_payments_service.dart';
import 'package:eguardimmo/features/agency/money/banking/online/viewmodels/online_viewmodels.dart';
import 'package:eguardimmo/features/agency/money/banking/services/banking_service.dart';
import 'package:eguardimmo/features/agency/money/banking/services/reconciliation_service.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/accounts_viewmodels.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/banking_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/book_lines_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/draft_reconciliation_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/lines_viewmodels.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/reconciliations_viewmodels.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/rules_viewmodels.dart';
import 'package:eguardimmo/features/agency/money/banking/viewmodels/statements_viewmodels.dart';
import 'package:eguardimmo/features/agency/services/agency_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'banking_fixtures.dart';

Future<void> _direct(Future<void> Function() action) => action();

Future<void> _declined(Future<void> Function() action) =>
    throw const ReauthDeclined();

Object? _writes(RecordedCall call) => switch (call.path.split('/').last) {
  'accounts' || 'close' || 'replace' => {'data': accountJson()},
  'accept' => {
    'data': {
      'accepted': <Object?>[],
      'skipped': <Object?>[],
      'replayed': false,
    },
  },
  'ignore' || 'restore' => {'data': lineJson(state: 'ignored')},
  'match' || 'settle' || 'undo' => {'data': matchJson()},
  'validate' => {'data': reconciliationJson(status: 'validated')},
  'statements' => {
    'data': statementJson(),
    'meta': {'rejected': <Object?>[]},
  },
  'preview' => {'data': previewJson()},
  'void' => {'data': statementJson()},
  _ when call.path.contains('/rules') => {'data': ruleJson()},
  _ when call.path.endsWith('/payments/account') => paymentAccountJson(
    url: 'https://connect.stripe.com/setup/e/abc',
  ),
  _ => {'data': accountJson()},
};

({FakeApiClient api, BankingApi server}) _server([
  Object? Function(RecordedCall)? onWrite,
]) {
  final server = BankingApi(onWrite: onWrite ?? _writes);
  return (api: FakeApiClient(server.call), server: server);
}

BankAccountDraft _draft() => BankAccountDraft(
  ledgerRole: LedgerRole.bank,
  label: 'Compte courant',
  holderName: 'Agence Rhône Immo',
  identifierKind: IdentifierKind.iban,
  identifier: 'FR7630006000011234567890189',
  reconciliationFrom: DateTime(2026),
  openingBalance: 0,
);

List<RecordedCall> _posts(FakeApiClient api) =>
    api.calls.where((c) => c.method != 'GET').toList();

void main() {
  group('comptes', () {
    test('synthèse : comptes et synthèse chargés ensemble', () async {
      final s = _server();
      final viewModel = BankAccountsViewModel(
        BankingService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      final home = viewModel.state.dataOrNull!;
      expect(home.accounts, hasLength(2));
      expect(home.overview.counts.unmatched, 4);
    });

    test('un solde par compte ouvert, relu compte par compte', () async {
      final s = _server();
      s.server.accounts = [
        accountJson(),
        accountJson(id: trustAccountId, status: 'closed'),
      ];
      final viewModel = BankAccountsViewModel(
        BankingService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.balances.keys, [accountId]);
      expect(
        s.api.calls.where((c) => c.query?['account_id'] == accountId),
        isNotEmpty,
      );
    });

    test('changer de compte relit la synthèse de ce compte', () async {
      final s = _server();
      final viewModel = BankAccountsViewModel(
        BankingService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      await viewModel.select(trustAccountId);
      expect(
        s.api.calls.last.query ?? s.api.calls[s.api.calls.length - 2].query,
        isNotNull,
      );
      expect(
        s.api.calls.where((c) => c.query?['account_id'] == trustAccountId),
        isNotEmpty,
      );
    });

    test('échec réseau : état d’erreur, pas de liste vide', () async {
      final api = FakeApiClient((_) => networkFailure());
      final viewModel = BankAccountsViewModel(BankingService(api), agencyOrgId);
      await viewModel.load();
      expect(viewModel.state, isA<Failed<dynamic>>());
    });

    test('403 two_factor_required : message clair en français', () async {
      final api = FakeApiClient((_) => twoFactorRequired());
      final viewModel = BankAccountsViewModel(BankingService(api), agencyOrgId);
      await viewModel.load();
      final failed = viewModel.state as Failed<dynamic>;
      expect(failed.message, BankingViewModel.twoFactorMessage);
      expect(failed.message, contains('double authentification'));
    });

    test('création : derrière la preuve d’identité, puis relecture', () async {
      final s = _server();
      var reauths = 0;
      final viewModel = AccountFormViewModel(
        BankingService(s.api),
        agencyOrgId,
        AccountFormMode.create,
      );
      await viewModel.load();
      final result = await viewModel.save(_draft(), (action) {
        reauths++;
        return action();
      });
      expect(result, isA<WriteDone>());
      expect(reauths, 1);
      final post = _posts(s.api).single;
      expect(post.path, '$bankingBase/accounts');
      expect(post.headers!['Idempotency-Key'], hasLength(greaterThan(7)));
    });

    test('création refusée en 422 : erreurs de champ conservées', () async {
      final s = _server(
        (_) => problem(
          422,
          'validation_failed',
          'Données invalides.',
          fieldErrors: {
            'identifier': ['L’IBAN n’est pas valide.'],
          },
        ),
      );
      final viewModel = AccountFormViewModel(
        BankingService(s.api),
        agencyOrgId,
        AccountFormMode.create,
      );
      await viewModel.load();
      final result = await viewModel.save(_draft(), _direct);
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).fieldErrors['identifier'], [
        'L’IBAN n’est pas valide.',
      ]);
    });

    test('preuve d’identité refusée : rien n’est envoyé', () async {
      final s = _server();
      final viewModel = AccountFormViewModel(
        BankingService(s.api),
        agencyOrgId,
        AccountFormMode.create,
      );
      await viewModel.load();
      expect(await viewModel.save(_draft(), _declined), isA<WriteIgnored>());
      expect(_posts(s.api), isEmpty);
    });

    test('double soumission ignorée : une seule requête', () async {
      final gate = Completer<void>();
      final s = _server();
      final viewModel = AccountFormViewModel(
        BankingService(s.api),
        agencyOrgId,
        AccountFormMode.create,
      );
      await viewModel.load();
      final first = viewModel.save(_draft(), (action) async {
        await gate.future;
        await action();
      });
      final second = await viewModel.save(_draft(), _direct);
      expect(second, isA<WriteIgnored>());
      gate.complete();
      expect(await first, isA<WriteDone>());
      expect(_posts(s.api), hasLength(1));
    });

    test('clôture : écriture protégée puis fiche relue', () async {
      final s = _server();
      final viewModel = BankAccountDetailViewModel(
        BankingService(s.api),
        agencyOrgId,
        accountId,
      );
      await viewModel.load();
      expect(await viewModel.close(_direct), isA<WriteDone>());
      expect(
        _posts(s.api).single.path,
        '$bankingBase/accounts/$accountId/close',
      );
      expect(viewModel.state, isA<Loaded<dynamic>>());
    });
  });

  group('relevés', () {
    test('liste vide : chargé sans élément', () async {
      final s = _server()..server.statements = [];
      final viewModel = StatementsViewModel(BankingService(s.api), agencyOrgId);
      await viewModel.load();
      expect(viewModel.state.dataOrNull, isEmpty);
    });

    test('import : aperçu puis import, double clic ignoré', () async {
      final s = _server();
      final viewModel = StatementImportViewModel(
        BankingService(s.api),
        agencyOrgId,
        accountId,
      );
      await viewModel.load();
      expect(await viewModel.runPreview(), isA<WriteIgnored>());
      viewModel.setFile((
        bytes: Uint8List.fromList('Date;Libellé;Montant'.codeUnits),
        name: 'releve.csv',
      ));
      expect(await viewModel.runPreview(), isA<WriteDone>());
      expect(viewModel.preview?.wouldImport, 10);
      expect(await viewModel.runImport(), isA<WriteDone>());
      expect(viewModel.result?.statement.id, statementId);
    });

    test('annulation d’un relevé : motif envoyé', () async {
      final s = _server();
      final viewModel = StatementViewModel(
        BankingService(s.api),
        agencyOrgId,
        statementId,
      );
      await viewModel.load();
      expect(await viewModel.voidStatement('Mauvais compte'), isA<WriteDone>());
      expect(_posts(s.api).single.body, {'reason': 'Mauvais compte'});
    });
  });

  group('lignes', () {
    BankLinesViewModel lines(FakeApiClient api, {LineFilter? filter}) =>
        BankLinesViewModel(
          BankingService(api),
          ReconciliationService(api),
          agencyOrgId,
          clock: () => DateTime(2026, 12, 21),
        );

    test('onglet : le filtre part au serveur à chaque changement', () async {
      final s = _server();
      final viewModel = lines(s.api);
      await viewModel.load();
      await viewModel.apply(const LineFilter(tab: LineTab.ignored));
      final queries = [
        for (final c in s.api.calls)
          if (c.path == '$bankingBase/lines') c.query!,
      ];
      expect(queries.first.containsKey('state'), isFalse);
      expect(queries.last['state'], 'ignored');
    });

    test(
      'relevé : le filtre garde son identifiant à chaque changement',
      () async {
        final s = _server();
        final viewModel = BankLinesViewModel(
          BankingService(s.api),
          ReconciliationService(s.api),
          agencyOrgId,
          clock: () => DateTime(2026, 12, 21),
          statementId: statementId,
        );
        await viewModel.load();
        await viewModel.apply(
          viewModel.filter.copyWith(direction: () => Direction.debit),
        );
        final queries = [
          for (final c in s.api.calls)
            if (c.path == '$bankingBase/lines') c.query!,
        ];
        expect(queries.every((q) => q['statement_id'] == statementId), isTrue);
        expect(queries.last['direction'], 'debit');
      },
    );

    test('suggestions sûres : acceptées en lot puis relues', () async {
      final s = _server();
      final viewModel = lines(s.api);
      await viewModel.load();
      expect(viewModel.preselected.map((e) => e.id), [suggestionId]);
      expect(await viewModel.acceptPreselected(), isA<WriteDone>());
      expect(_posts(s.api).single.body, {
        'suggestion_ids': [suggestionId],
      });
    });

    test('aucune suggestion sûre : rien n’est envoyé', () async {
      final s = _server()..server.lines = [lineJson(withSuggestion: false)];
      final viewModel = lines(s.api);
      await viewModel.load();
      expect(await viewModel.acceptPreselected(), isA<WriteIgnored>());
      expect(_posts(s.api), isEmpty);
    });

    test('fiche : ignorer envoie le verrou de la ligne et relit', () async {
      final s = _server();
      final viewModel = BankLineViewModel(
        BankingService(s.api),
        ReconciliationService(s.api),
        agencyOrgId,
        lineId,
      );
      await viewModel.load();
      final line = viewModel.state.dataOrNull!.line;
      expect(
        await viewModel.ignore(line, IgnoreReason.bankError),
        isA<WriteDone>(),
      );
      expect(_posts(s.api).single.body, {
        'reason': 'bank_error',
        'lock_version': 3,
      });
    });

    test(
      'fiche : suggestions relues pour une ligne à pointer seulement',
      () async {
        final s = _server();
        final open = BankLineViewModel(
          BankingService(s.api),
          ReconciliationService(s.api),
          agencyOrgId,
          lineId,
        );
        await open.load();
        expect(open.state.dataOrNull!.suggestions.map((e) => e.id), [
          suggestionId,
        ]);
        expect(
          s.api.calls.any((c) => c.path == '$bankingBase/suggestions'),
          isTrue,
        );
        final done = _server();
        done.server.lineBody = lineJson(
          state: 'ignored',
          withSuggestion: false,
        );
        final ignored = BankLineViewModel(
          BankingService(done.api),
          ReconciliationService(done.api),
          agencyOrgId,
          lineId,
        );
        await ignored.load();
        expect(ignored.state.dataOrNull!.suggestions, isEmpty);
        expect(
          done.api.calls.any((c) => c.path == '$bankingBase/suggestions'),
          isFalse,
        );
      },
    );

    test('ligne périmée (409) : message du serveur affiché', () async {
      final s = _server(
        (_) => problem(
          409,
          'bank_line_stale',
          'La ligne a changé : rechargez avant de réessayer.',
        ),
      );
      final viewModel = BankLineViewModel(
        BankingService(s.api),
        ReconciliationService(s.api),
        agencyOrgId,
        lineId,
      );
      await viewModel.load();
      final result = await viewModel.restore(viewModel.state.dataOrNull!.line);
      expect(result, isA<WriteRefused>());
      expect((result as WriteRefused).status, 409);
    });

    test('écritures candidates : sélection puis association', () async {
      final s = _server();
      final line = BankLine.fromJson(lineJson());
      final viewModel = BookLinesViewModel(
        ReconciliationService(s.api),
        agencyOrgId,
        line,
      );
      await viewModel.load();
      expect(await viewModel.match(), isA<WriteIgnored>());
      viewModel.toggle(viewModel.state.dataOrNull!.items.single);
      expect(viewModel.selected, {journalLineId});
      expect(await viewModel.match(), isA<WriteDone>());
      expect(_posts(s.api).single.body, {
        'journal_line_ids': [journalLineId],
        'lock_version': 3,
      });
    });

    test(
      'écritures candidates : tout le compte sans filtre de montant',
      () async {
        final s = _server();
        final line = BankLine.fromJson(lineJson());
        final viewModel = BookLinesViewModel(
          ReconciliationService(s.api),
          agencyOrgId,
          line,
          initialSameAmount: false,
        );
        await viewModel.load();
        final query = s.api.calls.last.query!;
        expect(query.containsKey('amount'), isFalse);
        viewModel.toggle(viewModel.state.dataOrNull!.items.single);
        viewModel.clearSelection();
        expect(viewModel.selected, isEmpty);
        expect(await viewModel.match(), isA<WriteIgnored>());
        expect(_posts(s.api), isEmpty);
      },
    );
  });

  group('brouillon de rapprochement', () {
    test('le brouillon le plus récent est retenu', () async {
      final s = _server();
      s.server.reconciliations = [
        reconciliationJson(status: 'validated'),
        reconciliationJson(),
      ];
      final viewModel = DraftReconciliationViewModel(
        ReconciliationService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.id, reconciliationId);
      expect(viewModel.state.dataOrNull!.isDraft, isTrue);
    });

    test('aucun brouillon : null, pas une erreur', () async {
      final s = _server();
      s.server.reconciliations = [reconciliationJson(status: 'validated')];
      final viewModel = DraftReconciliationViewModel(
        ReconciliationService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Loaded<dynamic>>());
      expect(viewModel.state.dataOrNull, isNull);
    });

    test('panne réseau : état d’erreur', () async {
      final api = FakeApiClient((_) => networkFailure());
      final viewModel = DraftReconciliationViewModel(
        ReconciliationService(api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Failed<dynamic>>());
    });
  });

  group('rapprochements', () {
    test('validation : écriture puis relecture de l’état', () async {
      final s = _server();
      final viewModel = ReconciliationViewModel(
        ReconciliationService(s.api),
        agencyOrgId,
        reconciliationId,
      );
      await viewModel.load();
      expect(await viewModel.validate(), isA<WriteDone>());
      expect(
        _posts(s.api).single.path,
        '$bankingBase/reconciliations/$reconciliationId/validate',
      );
    });

    test('construction : comptes actifs seulement', () async {
      final s = _server();
      s.server.accounts = [
        accountJson(),
        accountJson(id: trustAccountId, status: 'closed'),
      ];
      final viewModel = ReconciliationBuildViewModel(
        BankingService(s.api),
        ReconciliationService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state.dataOrNull!.map((a) => a.id), [accountId]);
    });
  });

  group('règles', () {
    test('création sans aucun verrou, modification avec', () async {
      final s = _server();
      final agency = AgencyService(s.api);
      final create = RuleFormViewModel(
        BankingService(s.api),
        ReconciliationService(s.api),
        agency,
        agencyOrgId,
      );
      await create.load();
      const draft = BankRuleDraft(
        name: 'Frais',
        action: RuleAction.suggestBankCharges,
        strong: true,
        active: true,
      );
      expect(await create.save(draft), isA<WriteDone>());
      final edit = RuleFormViewModel(
        BankingService(s.api),
        ReconciliationService(s.api),
        agency,
        agencyOrgId,
        rule: BankRule.fromJson(ruleJson()),
      );
      await edit.load();
      expect(await edit.save(draft), isA<WriteDone>());
      final posts = _posts(s.api);
      expect(posts.first.method, 'POST');
      expect(posts.last.method, 'PUT');
      expect((posts.last.body! as Map)['lock_version'], 2);
    });
  });

  group('paiements en ligne', () {
    test('onglet et recherche rechargent côté serveur', () async {
      final s = _server();
      final viewModel = OnlinePaymentsViewModel(
        OnlinePaymentsService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      await viewModel.selectTab(OnlineTab.failed);
      await viewModel.search('Hernandez');
      final queries = [for (final c in s.api.calls) c.query!];
      expect(queries.map((q) => q['tab']), ['all', 'failed', 'failed']);
      expect(queries.last['q'], 'Hernandez');
      expect(viewModel.state.dataOrNull!.items, hasLength(1));
    });

    test('trop de pages : liste tronquée signalée, pas silencieuse', () async {
      final s = _server()..server.onlineBody = onlinePageJson(lastPage: 11);
      final viewModel = OnlinePaymentsViewModel(
        OnlinePaymentsService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Failed<dynamic>>());
    });

    test('ouverture du compte : adresse conservée pour l’ouvrir', () async {
      final s = _server();
      final viewModel = PaymentAccountViewModel(
        OnlinePaymentsService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(await viewModel.onboard(_direct), isA<WriteDone>());
      expect(
        viewModel.pendingUrl,
        Uri.parse('https://connect.stripe.com/setup/e/abc'),
      );
    });

    test('ouverture sans preuve d’identité : aucune adresse', () async {
      final s = _server();
      final viewModel = PaymentAccountViewModel(
        OnlinePaymentsService(s.api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(await viewModel.onboard(_declined), isA<WriteIgnored>());
      expect(viewModel.pendingUrl, isNull);
      expect(_posts(s.api), isEmpty);
    });
  });
}

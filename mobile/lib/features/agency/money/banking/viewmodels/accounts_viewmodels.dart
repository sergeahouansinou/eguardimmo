import '../../../../../core/state/idempotent_writes.dart';
import '../models/bank_account.dart';
import '../models/bank_statement.dart';
import '../models/banking_overview.dart';
import '../services/banking_service.dart';
import 'banking_viewmodel.dart';

class const BankingHome({
  required final BankingOverview overview,
  required final List<BankAccount> accounts,
  final Map<String, BankingOverview> balances = const {},
}) {}

class BankAccountsViewModel(
  final BankingService _service,
  final String organization, {
  super.logger,
}) extends BankingViewModel<BankingHome> {
  String? _selectedId;

  String? get selectedId => _selectedId;

  Future<void> select(String? id) {
    if (id == _selectedId) return Future.value();
    _selectedId = id;
    return load();
  }

  @override
  Future<BankingHome> fetch() async {
    final (accounts, overview) = await parallel2(
      _service.accounts(organization),
      _service.overview(organization, accountId: _selectedId),
    );
    final open = [
      for (final account in accounts)
        if (!account.closed) account,
    ];
    final overviews = await Future.wait([
      for (final account in open)
        _service.overview(organization, accountId: account.id),
    ]);
    return BankingHome(
      overview: overview,
      accounts: accounts,
      balances: {
        for (var i = 0; i < open.length; i++) open[i].id: overviews[i],
      },
    );
  }
}

class const AccountDetail({
  required final BankAccount account,
  required final List<BankStatement> statements,
}) {}

class BankAccountDetailViewModel(
  final BankingService _service,
  final String organization,
  final String accountId, {
  super.logger,
}) extends BankingViewModel<AccountDetail>
    with IdempotentWrites<AccountDetail> {
  @override
  Future<AccountDetail> fetch() async {
    final (account, statements) = await parallel2(
      _service.account(organization, accountId),
      _service.statements(organization, accountId: accountId),
    );
    return AccountDetail(account: account, statements: statements);
  }

  Future<WriteResult> close(ReauthRunner reauth) async {
    final result = await write(
      'close|$accountId',
      (_) => reauth(() => _service.closeAccount(organization, accountId)),
    );
    if (result is WriteDone) await load();
    return result;
  }
}

enum AccountFormMode(final String title, final String submit) {
  create('Nouveau compte', 'Ajouter le compte'),
  edit('Modifier le compte', 'Enregistrer'),
  replace('Remplacer le compte', 'Remplacer le compte'),
}

class AccountFormViewModel(
  final BankingService _service,
  final String organization,
  final AccountFormMode mode, {
  final BankAccount? account,
  super.logger,
}) extends BankingViewModel<String> with IdempotentWrites<String> {
  @override
  Future<String> fetch() async =>
      account?.currency ?? await _service.currency(organization);

  Future<WriteResult> save(BankAccountDraft draft, ReauthRunner reauth) {
    final target = account;
    final fingerprint =
        '${mode.name}|${target?.id}|${draft.label}|${draft.identifier}|'
        '${draft.openingBalance}|${draft.reconciliationFrom}|'
        '${draft.csvProfile?.toJson()}|${draft.ledgerRole?.key}';
    return write(
      fingerprint,
      (key) => reauth(() async {
        if (mode != AccountFormMode.create && target == null) {
          throw StateError('Compte à modifier manquant');
        }
        switch ((mode, target)) {
          case (AccountFormMode.edit, final BankAccount current):
            await _service.updateAccount(
              organization,
              current.id,
              label: draft.label,
              csvProfile: draft.csvProfile,
            );
          case (AccountFormMode.replace, final BankAccount current):
            await _service.replaceAccount(
              organization,
              current.id,
              draft,
              idempotencyKey: key,
            );
          default:
            await _service.createAccount(
              organization,
              draft,
              idempotencyKey: key,
            );
        }
      }),
    );
  }
}

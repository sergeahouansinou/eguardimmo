import '../models/account_ledger.dart';
import '../models/ledger_account.dart';
import '../models/ledger_refs.dart';
import '../models/ledger_summary.dart';
import '../services/accounting_service.dart';
import 'accounting_loader.dart';

class const LedgerData({
  required final List<LedgerAccount> accounts,
  required final String? currency,
  required final List<String> currencies,
  required final LedgerSummary? summary,
  required final AccountLedger? ledger,
}) {}

class LedgerViewModel(
  final AccountingService _service,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  final String? account,
  final String? currency,
  super.logger,
}) extends AccountingLoader<LedgerData> {
  static const preferredRole = 'tenant_receivable';

  List<LedgerAccount>? _accounts;
  late String? _account = account;
  late String? _currency = currency;
  PartyRef? _party;
  late DateTime _from = DateTime(clock().year);
  late DateTime _to = _today;

  DateTime get _today => DateTime(clock().year, clock().month, clock().day);

  String? get accountId => _account;
  PartyRef? get party => _party;
  DateTime get from => _from;
  DateTime get to => _to;
  String? get selectedCurrency => _currency;

  LedgerAccount? get selectedAccount {
    final accounts = _accounts;
    if (accounts == null || _account == null) return null;
    for (final candidate in accounts) {
      if (candidate.id == _account) return candidate;
    }
    return null;
  }

  @override
  Future<LedgerData> fetch() async {
    final accounts = _accounts ??= await _service.accounts(organization);
    final currencies = <String>{
      for (final candidate in accounts) ...candidate.currencies,
    }.toList()..sort();
    final chosen = currencyChoice(currencies, _currency);
    _currency = chosen;
    if (chosen == null) {
      return LedgerData(
        accounts: accounts,
        currency: null,
        currencies: currencies,
        summary: null,
        ledger: null,
      );
    }
    _account ??= _defaultAccount(accounts, chosen);
    final account = _account;
    final (summary, ledger) = await (
      _service.summary(organization, currency: chosen),
      account == null
          ? Future<AccountLedger?>.value()
          : _service.ledger(
              organization,
              account: account,
              currency: chosen,
              from: _from,
              to: _to,
              party: _party?.id,
            ),
    ).wait;
    return LedgerData(
      accounts: accounts,
      currency: chosen,
      currencies: currencies,
      summary: summary,
      ledger: ledger,
    );
  }

  Future<void> selectAccount(LedgerAccount account) {
    _account = account.id;
    _party = null;
    return load(keepPrevious: false);
  }

  Future<void> selectParty(PartyRef? party) {
    _party = party;
    return load(keepPrevious: false);
  }

  Future<void> selectCurrency(String currency) {
    _currency = currency;
    _party = null;
    return load(keepPrevious: false);
  }

  Future<void> setPeriod(DateTime from, DateTime to) {
    _from = from;
    _to = to;
    return load(keepPrevious: false);
  }

  Future<void> refresh() {
    _accounts = null;
    return load();
  }

  static String? _defaultAccount(
    List<LedgerAccount> accounts,
    String currency,
  ) {
    final withBalance = [
      for (final candidate in accounts)
        if (candidate.balanceIn(currency) != null) candidate,
    ];
    for (final candidate in withBalance) {
      if (candidate.role == preferredRole) return candidate.id;
    }
    return withBalance.firstOrNull?.id;
  }
}

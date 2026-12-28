import '../models/account_ledger.dart';
import '../models/ledger_account.dart';
import '../models/ledger_kind.dart';
import '../models/ledger_options.dart';
import '../models/ledger_refs.dart';
import '../models/ledger_row.dart';
import '../models/ledger_view.dart';
import '../services/accounting_service.dart';
import 'accounting_loader.dart';

class const LedgerData({
  required final List<LedgerAccount> accounts,
  required final String? currency,
  required final List<String> currencies,
  required final LedgerAccount? account,
  required final List<LedgerRow> rows,
}) {}

/// Grand livre des locataires : le relevé du compte de créances (et, sur
/// demande, celui des charges) vient du serveur ; le tri et l'inclusion des
/// frais de recouvrement ne font que filtrer les lignes reçues.
class LedgerViewModel(
  final AccountingService _service,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  final String? account,
  final String? currency,
  super.logger,
}) extends AccountingLoader<LedgerData> {
  static const preferredRole = 'tenant_receivable';
  static const chargesRole = 'expenses';

  List<LedgerAccount>? _accounts;
  late String? _account = account;
  late String? _currency = currency;
  PartyRef? _party;
  late LedgerOptions _options = defaults;
  bool _newestFirst = true;

  LedgerOptions get defaults => LedgerOptions.defaults(clock());
  LedgerOptions get options => _options;
  PartyRef? get party => _party;
  bool get newestFirst => _newestFirst;

  /// Les charges ne s'ajoutent qu'au relevé de tous les tiers, et pas à
  /// celui du compte de charges lui-même.
  bool get chargesAvailable =>
      _party == null && state.dataOrNull?.account?.role != chargesRole;

  LedgerView? get view {
    final data = state.dataOrNull;
    final currency = data?.currency;
    if (data == null || currency == null) return null;
    final shown = [
      for (final row in data.rows)
        if (_options.fees || row.kind != LedgerKind.fee) row,
    ];
    final indexed = [for (var i = 0; i < shown.length; i++) (i, shown[i])]
      ..sort((a, b) {
        final byDate = a.$2.line.date.compareTo(b.$2.line.date);
        final byReference = a.$2.line.reference.compareTo(b.$2.line.reference);
        final order = byDate != 0
            ? byDate
            : byReference != 0
            ? byReference
            : a.$1.compareTo(b.$1);
        return _newestFirst ? -order : order;
      });
    return LedgerView.of([for (final entry in indexed) entry.$2], currency);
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
        account: null,
        rows: const [],
      );
    }
    _account ??= _defaultAccount(accounts, chosen);
    final main = _account;
    final selected = _accountById(accounts, main);
    final charges = _options.charges && _party == null
        ? _chargesAccount(accounts, chosen)
        : null;
    final (mainLedger, chargesLedger) = await (
      main == null
          ? Future<AccountLedger?>.value()
          : _ledger(main, chosen, _party?.id),
      charges == null || charges.id == main
          ? Future<AccountLedger?>.value()
          : _ledger(charges.id, chosen, null),
    ).wait;
    return LedgerData(
      accounts: accounts,
      currency: chosen,
      currencies: currencies,
      account: selected,
      rows: [
        if (mainLedger != null) ...LedgerRow.allOf(mainLedger),
        if (chargesLedger != null) ...LedgerRow.allOf(chargesLedger),
      ],
    );
  }

  Future<AccountLedger> _ledger(
    String account,
    String currency,
    String? party,
  ) => _service.ledger(
    organization,
    account: account,
    currency: currency,
    from: _options.from,
    to: _options.to,
    party: party,
  );

  static LedgerAccount? _accountById(List<LedgerAccount> accounts, String? id) {
    for (final candidate in accounts) {
      if (candidate.id == id) return candidate;
    }
    return null;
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

  Future<void> apply(LedgerOptions next) {
    final previous = _options;
    _options = next;
    final needsServer =
        previous.from != next.from ||
        previous.to != next.to ||
        previous.charges != next.charges;
    if (!needsServer) {
      notifySafely();
      return Future.value();
    }
    return load(keepPrevious: false);
  }

  void toggleOrder() {
    _newestFirst = !_newestFirst;
    notifySafely();
  }

  Future<void> refresh() {
    _accounts = null;
    return load();
  }

  static LedgerAccount? _chargesAccount(
    List<LedgerAccount> accounts,
    String currency,
  ) {
    for (final candidate in accounts) {
      if (candidate.role == chargesRole &&
          candidate.currencies.contains(currency)) {
        return candidate;
      }
    }
    return null;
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

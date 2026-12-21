import '../../../../../core/models/money.dart';
import '../models/ledger_account.dart';
import '../services/accounting_service.dart';
import 'accounting_loader.dart';

class const BalanceRow({
  required final LedgerAccount account,
  required final AccountMovement movement,
}) {}

class const TrialBalance({
  required final List<BalanceRow> rows,
  required final String? currency,
  required final List<String> currencies,
  required final Money? totalDebit,
  required final Money? totalCredit,
}) {}

class TrialBalanceViewModel(
  final AccountingService _service,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AccountingLoader<TrialBalance> {
  late DateTime _from = DateTime(clock().year);
  late DateTime _to = DateTime(clock().year, clock().month, clock().day);
  String? _currency;

  DateTime get from => _from;
  DateTime get to => _to;
  String? get currency => _currency;

  @override
  Future<TrialBalance> fetch() async {
    final accounts = await _service.accounts(
      organization,
      from: _from,
      asOf: _to,
    );
    final currencies = <String>{
      for (final account in accounts)
        for (final movement in account.movements) movement.currency,
    }.toList()..sort();
    final chosen = currencyChoice(currencies, _currency);
    _currency = chosen;
    if (chosen == null) {
      return TrialBalance(
        rows: const [],
        currency: null,
        currencies: currencies,
        totalDebit: null,
        totalCredit: null,
      );
    }
    final rows = <BalanceRow>[];
    for (final account in accounts) {
      final movement = account.movementIn(chosen);
      if (movement != null) {
        rows.add(BalanceRow(account: account, movement: movement));
      }
    }
    return TrialBalance(
      rows: rows,
      currency: chosen,
      currencies: currencies,
      totalDebit: rows.fold<Money>(
        Money(0, chosen),
        (sum, row) => sum + row.movement.debit,
      ),
      totalCredit: rows.fold<Money>(
        Money(0, chosen),
        (sum, row) => sum + row.movement.credit,
      ),
    );
  }

  Future<void> setPeriod(DateTime from, DateTime to) {
    _from = from;
    _to = to;
    return load(keepPrevious: false);
  }

  Future<void> selectCurrency(String currency) {
    _currency = currency;
    return load(keepPrevious: false);
  }
}

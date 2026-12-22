import '../../../../../core/state/idempotent_writes.dart';
import '../models/bank_account.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';
import '../models/bank_match.dart';
import '../models/banking_overview.dart';
import '../models/line_filter.dart';
import '../services/banking_service.dart';
import '../services/reconciliation_service.dart';
import 'banking_viewmodel.dart';

class const LinesData({
  required final List<BankLine> lines,
  required final BankingCounts counts,
  required final List<BankAccount> accounts,
}) {
  BankAccount? account(String id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }
}

class BankLinesViewModel(
  final BankingService _banking,
  final ReconciliationService _service,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  final String? statementId,
  super.logger,
}) extends BankingViewModel<LinesData> with IdempotentWrites<LinesData> {
  late LineFilter _filter = LineFilter(
    tab: LineTab.all,
    statementId: statementId,
  );

  LineFilter get filter => _filter;

  Future<void> apply(LineFilter next) {
    _filter = next;
    return load(keepPrevious: false);
  }

  @override
  Future<LinesData> fetch() async {
    final (lines, counts, accounts) = await parallel3(
      _service.lines(organization, filter: _filter, today: clock()),
      _banking.counts(organization),
      _banking.accounts(organization),
    );
    return LinesData(lines: lines, counts: counts, accounts: accounts);
  }

  List<BankSuggestion> get preselected => [
    for (final line in state.dataOrNull?.lines ?? const <BankLine>[])
      if (line.suggestion case final suggestion? when suggestion.preselected)
        suggestion,
  ];

  Future<WriteResult> acceptPreselected() {
    final ids = [for (final suggestion in preselected) suggestion.id]..sort();
    if (ids.isEmpty) return Future.value(const WriteIgnored());
    final batch = ids.take(50).toList();
    return write('accept|${batch.join(',')}', (key) async {
      await _service.acceptSuggestions(
        organization,
        batch,
        idempotencyKey: key,
      );
    }).then((result) async {
      if (result is WriteDone) await load();
      return result;
    });
  }
}

class const LineDetail({
  required final BankLine line,
  required final BankAccount? account,
  final BankMatch? match,
  final List<BankSuggestion> suggestions = const [],
}) {}

class BankLineViewModel(
  final BankingService _banking,
  final ReconciliationService _service,
  final String organization,
  final String lineId, {
  super.logger,
}) extends BankingViewModel<LineDetail> with IdempotentWrites<LineDetail> {
  @override
  Future<LineDetail> fetch() async {
    final line = await _service.line(organization, lineId);
    final matchId = line.matchId;
    final (match, account, suggestions) = await parallel3(
      matchId == null
          ? Future<BankMatch?>.value()
          : _service.match(organization, matchId),
      _banking.account(organization, line.accountId),
      line.state == LineState.unmatched
          ? _service.suggestions(organization, [lineId])
          : Future.value(const <BankSuggestion>[]),
    );
    return LineDetail(
      line: line,
      match: match,
      account: account,
      suggestions: suggestions,
    );
  }

  Future<WriteResult> _then(Future<WriteResult> pending) async {
    final result = await pending;
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> acceptSuggestion(BankSuggestion suggestion) => _then(
    write('accept|${suggestion.id}', (key) async {
      await _service.acceptSuggestions(organization, [
        suggestion.id,
      ], idempotencyKey: key);
    }),
  );

  Future<WriteResult> bankCharges(BankLine line) => _then(
    write('charges|$lineId|${line.lockVersion}', (key) async {
      await _service.settleBankCharges(
        organization,
        lineId,
        lockVersion: line.lockVersion,
        idempotencyKey: key,
      );
    }),
  );

  Future<WriteResult> ignore(BankLine line, IgnoreReason reason) => _then(
    write('ignore|$lineId|${line.lockVersion}|${reason.key}', (_) async {
      await _service.ignoreLine(
        organization,
        lineId,
        reason: reason,
        lockVersion: line.lockVersion,
      );
    }),
  );

  Future<WriteResult> restore(BankLine line) => _then(
    write('restore|$lineId|${line.lockVersion}', (_) async {
      await _service.restoreLine(
        organization,
        lineId,
        lockVersion: line.lockVersion,
      );
    }),
  );

  Future<WriteResult> undo(BankMatch match, String reason) => _then(
    write('undo|${match.id}|$reason', (_) async {
      await _service.undoMatch(organization, match.id, reason);
    }),
  );
}

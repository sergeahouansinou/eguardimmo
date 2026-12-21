import 'dart:typed_data';

import '../../../../../core/state/idempotent_writes.dart';
import '../models/bank_account.dart';
import '../models/bank_enums.dart';
import '../models/bank_statement.dart';
import '../services/banking_service.dart';
import 'banking_viewmodel.dart';

class StatementsViewModel(
  final BankingService _service,
  final String organization, {
  final String? accountId,
  super.logger,
}) extends BankingViewModel<List<BankStatement>> {
  @override
  Future<List<BankStatement>> fetch() =>
      _service.statements(organization, accountId: accountId);
}

class StatementViewModel(
  final BankingService _service,
  final String organization,
  final String statementId, {
  super.logger,
}) extends BankingViewModel<BankStatement>
    with IdempotentWrites<BankStatement> {
  @override
  Future<BankStatement> fetch() =>
      _service.statement(organization, statementId);

  String get filePath => _service.statementFilePath(organization, statementId);

  Future<WriteResult> voidStatement(String reason) async {
    final result = await write(
      'void|$statementId|$reason',
      (_) => _service.voidStatement(organization, statementId, reason),
    );
    if (result is WriteDone) await load();
    return result;
  }
}

typedef StatementFile = ({Uint8List bytes, String name});

class StatementImportViewModel(
  final BankingService _service,
  final String organization,
  final String accountId, {
  super.logger,
}) extends BankingViewModel<BankAccount> with IdempotentWrites<BankAccount> {
  StatementFormat _format = StatementFormat.csv;
  StatementFile? _file;
  StatementPreview? _preview;
  StatementImport? _result;

  StatementFormat get format => _format;
  StatementFile? get file => _file;
  StatementPreview? get preview => _preview;
  StatementImport? get result => _result;

  @override
  Future<BankAccount> fetch() => _service.account(organization, accountId);

  void setFormat(StatementFormat format) {
    if (format == _format) return;
    _format = format;
    _preview = null;
    notifySafely();
  }

  void setFile(StatementFile? file) {
    _file = file;
    _preview = null;
    _result = null;
    notifySafely();
  }

  String get _fingerprint {
    final current = _file;
    return 'import|$accountId|${_format.key}|'
        '${current == null ? 0 : Object.hashAll(current.bytes)}';
  }

  Future<WriteResult> runPreview() {
    final current = _file;
    if (current == null) return Future.value(const WriteIgnored());
    return write('preview|$_fingerprint', (_) async {
      _preview = await _service.previewStatement(
        organization,
        accountId,
        bytes: current.bytes,
        fileName: current.name,
        format: _format,
      );
    });
  }

  Future<WriteResult> runImport() {
    final current = _file;
    if (current == null) return Future.value(const WriteIgnored());
    return write(_fingerprint, (key) async {
      _result = await _service.importStatement(
        organization,
        accountId,
        bytes: current.bytes,
        fileName: current.name,
        format: _format,
        idempotencyKey: key,
      );
    });
  }
}

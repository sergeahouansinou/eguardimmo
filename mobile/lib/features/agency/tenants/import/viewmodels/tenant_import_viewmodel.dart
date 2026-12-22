import 'package:flutter/foundation.dart';

import '../../../../../core/reauth/reauth_guard.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/services/app_logger.dart';
import '../../../../../core/services/attachment_picker.dart';
import '../../../../../core/utils/api_error_text.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/idempotency_key.dart';
import '../models/import_problem_reader.dart';
import '../models/import_results.dart';
import '../models/import_row.dart';
import '../models/import_settings.dart';
import '../models/workbook.dart';
import '../services/import_row_parser.dart';
import '../services/party_import_service.dart';
import '../services/spreadsheet_reader.dart';

typedef ChosenFile = ({String name, int bytes, Workbook book});

class TenantImportViewModel(
  final PartyImportService _service,
  final AttachmentPicker _picker,
  final String _organization,
) extends ChangeNotifier {
  static const requiredFile = 'Choisissez un fichier XLSX ou CSV.';
  static const requiredSheet = 'Indiquez le nom de la feuille.';
  static const requiredRow = 'Indiquez un numéro de ligne (1 ou plus).';
  static const requiredName = 'La colonne du nom est obligatoire (une lettre).';

  String sheet = 'Locataires';
  String firstRow = '2';
  String nameColumn = 'A';
  String firstNameColumn = 'B';
  String emailColumn = 'C';
  String phoneColumn = 'D';
  String addressColumn = 'E';
  bool allowDuplicates = false;

  ChosenFile? _file;
  String? _fileError;
  String? _sheetError;
  String? _failure;
  ImportOutcome? _outcome;
  bool _tried = false;
  bool _busy = false;
  bool _disposed = false;
  String _clientId = IdempotencyKey.generate();
  String? _fingerprint;

  ChosenFile? get file => _file;
  ImportOutcome? get outcome => _outcome;
  bool get busy => _busy;
  String? get failure => _failure;
  bool get canForce =>
      _outcome is ImportFailure &&
      (_outcome! as ImportFailure).kind == ImportFailureKind.duplicate;

  String? get fileMessage =>
      _fileError ?? (_tried && _file == null ? requiredFile : null);
  String? get sheetMessage =>
      _sheetError ?? (_tried && sheet.trim().isEmpty ? requiredSheet : null);
  String? get rowMessage =>
      _tried && _firstRowNumber == null ? requiredRow : null;
  String? get nameMessage => _tried && !_nameColumnValid ? requiredName : null;

  int? get _firstRowNumber {
    final text = firstRow.trim();
    return RegExp(r'^[1-9]\d{0,3}$').hasMatch(text) ? int.parse(text) : null;
  }

  bool get _nameColumnValid => ImportSettings.columnIndex(nameColumn) != null;

  bool get _valid =>
      _file != null &&
      sheet.trim().isNotEmpty &&
      _firstRowNumber != null &&
      _nameColumnValid;

  ImportSettings get _settings => ImportSettings(
    sheet: sheet,
    firstRow: _firstRowNumber ?? 2,
    name: nameColumn,
    firstName: firstNameColumn,
    email: emailColumn,
    phone: phoneColumn,
    address: addressColumn,
  );

  String? get fileSummary {
    final chosen = _file;
    if (chosen == null) return null;
    final size = Formatters.fileSize(chosen.bytes);
    final found = chosen.book.named(sheet);
    if (found == null || _firstRowNumber == null || !_nameColumnValid) {
      return '$size · appuyer pour retirer';
    }
    final lines = ImportRowParser.countLines(found, _settings);
    return '$size · $lines ${lines > 1 ? 'lignes' : 'ligne'} · appuyer pour retirer';
  }

  void update({
    String? sheet,
    String? firstRow,
    String? nameColumn,
    String? firstNameColumn,
    String? emailColumn,
    String? phoneColumn,
    String? addressColumn,
  }) {
    this.sheet = sheet ?? this.sheet;
    this.firstRow = firstRow ?? this.firstRow;
    this.nameColumn = nameColumn ?? this.nameColumn;
    this.firstNameColumn = firstNameColumn ?? this.firstNameColumn;
    this.emailColumn = emailColumn ?? this.emailColumn;
    this.phoneColumn = phoneColumn ?? this.phoneColumn;
    this.addressColumn = addressColumn ?? this.addressColumn;
    if (sheet != null) _sheetError = null;
    _notify();
  }

  void setAllowDuplicates(bool value) {
    allowDuplicates = value;
    _notify();
  }

  Future<void> choose() async {
    if (_file != null) {
      _file = null;
      _fileError = null;
      _sheetError = null;
      _notify();
      return;
    }
    final List<PickedAttachment> picked;
    try {
      picked = await _picker.pick(extensions: const {'xlsx', 'csv'});
    } on Exception catch (error, stack) {
      const AppLogger().error(
        'Choix du fichier impossible',
        error: error,
        stack: stack,
      );
      _fileError = 'Le fichier n’a pas pu être ouvert. Réessayez.';
      _notify();
      return;
    }
    if (picked.isEmpty) return;
    final item = picked.first;
    try {
      final book = SpreadsheetReader.read(item.bytes, item.name);
      _file = (name: item.name, bytes: item.bytes.length, book: book);
      _fileError = null;
      _sheetError = null;
      if (!book.isCsv && book.named(sheet) == null) {
        sheet = book.sheets.first.name;
      }
    } on FormatException catch (error) {
      _file = null;
      _fileError = error.message;
    }
    _notify();
  }

  Future<void> submit({bool force = false}) async {
    if (_busy) return;
    _tried = true;
    _failure = null;
    _sheetError = null;
    if (force) allowDuplicates = true;
    if (!_valid) return _notify();
    final chosen = _file!;
    final found = chosen.book.named(sheet);
    if (found == null) {
      _sheetError =
          'La feuille « ${sheet.trim()} » est introuvable. Feuilles du fichier : ${chosen.book.sheetNames}.';
      return _notify();
    }
    final parsed = ImportRowParser.parse(found, _settings);
    if (parsed.fatal != null) {
      _fileError = parsed.fatal;
      return _notify();
    }
    _fileError = null;
    if (parsed.problems.isNotEmpty) {
      _outcome = ImportFailure(
        kind: ImportFailureKind.invalid,
        total: parsed.problems.length,
        problems: parsed.problems,
      );
      return _notify();
    }
    await _send(parsed.rows);
  }

  Future<void> _send(List<ImportRow> rows) async {
    final fingerprint =
        '$allowDuplicates|${rows.map((r) => '${r.line}:${r.lastName}:${r.firstName}:${r.email}:${r.phone}:${r.address?.line1}').join('/')}';
    if (fingerprint != _fingerprint) {
      _clientId = IdempotencyKey.generate();
      _fingerprint = fingerprint;
    }
    _busy = true;
    _notify();
    try {
      final count = await _service.importRows(
        _organization,
        clientId: _clientId,
        allowDuplicates: allowDuplicates,
        rows: rows,
      );
      _outcome = ImportSuccess(
        count: count,
        preview: [for (final row in rows.take(3)) row.person],
      );
      _rotate();
    } on ApiException catch (error) {
      if (IdempotencyKey.isDefinitiveRefusal(error)) _rotate();
      _outcome = ImportProblemReader.read(error, rows);
      if (_outcome == null) _failure = ApiErrorText.of(error);
    } on ReauthDeclined {
      _failure = null;
    } on Exception catch (error, stack) {
      const AppLogger().error('Import impossible', error: error, stack: stack);
      _failure = 'Une erreur est survenue. Réessayez dans un instant.';
    } finally {
      _busy = false;
      _notify();
    }
  }

  void backToForm() {
    _outcome = null;
    _tried = false;
    _notify();
  }

  void _rotate() {
    _clientId = IdempotencyKey.generate();
    _fingerprint = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

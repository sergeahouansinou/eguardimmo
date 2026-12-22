import '../models/import_results.dart';
import '../models/import_row.dart';
import '../models/import_settings.dart';
import '../models/workbook.dart';

typedef ParsedImport = ({
  List<ImportRow> rows,
  List<ImportProblem> problems,
  String? fatal,
});

/// Transforme les lignes d'une feuille en fiches à importer. Mêmes règles de
/// cellule que l'import des contacts du web ; le serveur les revalide.
abstract final class ImportRowParser() {
  static const maxRows = 500;
  static const headerHint = 'La ligne 1 semble être l’en-tête du fichier';
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _phone = RegExp(r'^(?:[+(\d][\d\s().\-/]*)?$');
  static final _angle = RegExp(r'[<>]');
  static final _formula = RegExp(r'^[=+\-@]');
  static final _address = RegExp(r'^(.+)[,;\s]+(\d{4,6})\s+(.+)$');

  static int countLines(WorkbookSheet sheet, ImportSettings settings) {
    var count = 0;
    for (var i = settings.firstRow - 1; i < sheet.rows.length; i++) {
      if (!_isBlank(sheet.rows[i], settings)) count++;
    }
    return count;
  }

  static ParsedImport parse(WorkbookSheet sheet, ImportSettings settings) {
    final rows = <ImportRow>[];
    final problems = <ImportProblem>[];
    for (var i = settings.firstRow - 1; i < sheet.rows.length; i++) {
      final cells = sheet.rows[i];
      if (_isBlank(cells, settings)) continue;
      final line = i + 1;
      final reasons = <String>[];
      final lastName = _cell(cells, settings.name);
      final firstName = _cell(cells, settings.firstName);
      final email = _cell(cells, settings.email);
      final phone = _cell(cells, settings.phone);
      final raw = _cell(cells, settings.address);
      if (lastName.isEmpty) reasons.add('Nom : le nom est obligatoire.');
      reasons
        ..addAll(_text('Nom', lastName, 120))
        ..addAll(_text('Prénom', firstName, 120));
      _checkEmail(email, reasons);
      _checkPhone(phone, reasons);
      final address = _splitAddress(raw, reasons);
      if (reasons.isNotEmpty) {
        problems.add(
          ImportProblem(
            line: line,
            title: reasons.first,
            hint: line == 1
                ? headerHint
                : reasons.skip(1).isNotEmpty
                ? reasons.skip(1).join(' · ')
                : [firstName, lastName].where((p) => p.isNotEmpty).join(' '),
          ),
        );
        continue;
      }
      rows.add(
        ImportRow(
          line: line,
          lastName: lastName,
          firstName: firstName,
          email: email,
          phone: phone,
          address: address,
        ),
      );
    }
    if (problems.isEmpty && rows.isEmpty) {
      return (
        rows: rows,
        problems: problems,
        fatal:
            'Le fichier ne contient aucun locataire à partir de la ligne ${settings.firstRow}.',
      );
    }
    if (rows.length + problems.length > maxRows) {
      return (
        rows: const [],
        problems: const [],
        fatal:
            'Le fichier dépasse $maxRows lignes : découpez-le en plusieurs fichiers.',
      );
    }
    return (rows: rows, problems: problems, fatal: null);
  }

  static bool _isBlank(List<String> cells, ImportSettings settings) => [
    settings.name,
    settings.firstName,
    settings.email,
    settings.phone,
    settings.address,
  ].every((column) => _cell(cells, column).isEmpty);

  static String _cell(List<String> cells, String column) {
    final index = ImportSettings.columnIndex(column);
    if (index == null || index >= cells.length) return '';
    return cells[index].trim();
  }

  static List<String> _text(String label, String value, int max) => [
    if (value.length > max) '$label : $max caractères au plus.',
    if (_angle.hasMatch(value))
      '$label : les caractères < et > ne sont pas autorisés.',
    if (_formula.hasMatch(value))
      '$label : une valeur ne peut pas commencer par =, +, - ou @ (formule de tableur).',
  ];

  static void _checkEmail(String value, List<String> reasons) {
    if (value.isEmpty) return;
    if (value.length > 254) {
      reasons.add('E-mail : 254 caractères au plus.');
    } else if (_formula.hasMatch(value) || !_email.hasMatch(value)) {
      reasons.add('E-mail : « $value » n’est pas une adresse valide');
    }
  }

  static void _checkPhone(String value, List<String> reasons) {
    if (value.isEmpty) return;
    if (value.length > 32) {
      reasons.add('Téléphone : 32 caractères au plus.');
    } else if (!_phone.hasMatch(value)) {
      reasons.add('Téléphone : « $value » n’est pas un numéro valide');
    }
  }

  static ({String line1, String postalCode, String city})? _splitAddress(
    String raw,
    List<String> reasons,
  ) {
    if (raw.isEmpty) return null;
    final match = _address.firstMatch(raw);
    final problems = _text('Adresse', raw, 400);
    if (problems.isNotEmpty) {
      reasons.addAll(problems);
      return null;
    }
    if (match == null) {
      reasons.add(
        'Adresse : « $raw » doit indiquer la rue, le code postal et la ville',
      );
      return null;
    }
    return (
      line1: match.group(1)!.trim(),
      postalCode: match.group(2)!,
      city: match.group(3)!.trim(),
    );
  }
}

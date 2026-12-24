import 'dart:convert';
import 'dart:typed_data';

import '../models/workbook.dart';

/// Lecteur CSV : UTF-8 (avec ou sans BOM), à défaut Windows-1252/Latin-1 comme
/// l'exportent les tableurs ; séparateur `;`, `,` ou tabulation détecté.
abstract final class CsvReader() {
  static Workbook read(Uint8List bytes) {
    final text = _decode(bytes);
    final rows = parse(text, _delimiter(text));
    if (rows.length > Workbook.maxRows) {
      throw const FormatException('Le fichier dépasse 20 000 lignes.');
    }
    return Workbook([WorkbookSheet('', rows)], isCsv: true);
  }

  static String _decode(Uint8List bytes) {
    final body =
        bytes.length >= 3 &&
            bytes[0] == 0xEF &&
            bytes[1] == 0xBB &&
            bytes[2] == 0xBF
        ? bytes.sublist(3)
        : bytes;
    try {
      return utf8.decode(body);
    } on FormatException {
      return latin1.decode(body);
    }
  }

  static String _delimiter(String text) {
    final firstLine = text.split(RegExp(r'\r\n|\n|\r')).first;
    var best = ';';
    var bestCount = 0;
    for (final candidate in const [';', ',', '\t']) {
      final count = _outsideQuotes(firstLine, candidate);
      if (count > bestCount) {
        best = candidate;
        bestCount = count;
      }
    }
    return best;
  }

  static int _outsideQuotes(String line, String delimiter) {
    var quoted = false;
    var count = 0;
    for (var i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        quoted = !quoted;
      } else if (char == delimiter && !quoted) {
        count++;
      }
    }
    return count;
  }

  static List<List<String>> parse(String text, String delimiter) {
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;
    var touched = false;

    void endCell() {
      row.add(cell.toString());
      cell.clear();
    }

    void endRow() {
      endCell();
      rows.add(row);
      row = <String>[];
      touched = false;
    }

    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (quoted) {
        if (char == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          cell.write(char);
        }
        continue;
      }
      if (char == '"' && cell.isEmpty) {
        quoted = true;
        touched = true;
      } else if (char == delimiter) {
        endCell();
        touched = true;
      } else if (char == '\n' || char == '\r') {
        if (char == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        endRow();
      } else {
        cell.write(char);
        touched = true;
      }
      if (rows.length > Workbook.maxRows) return rows;
    }
    if (touched || cell.isNotEmpty || row.isNotEmpty) endRow();
    return rows;
  }
}

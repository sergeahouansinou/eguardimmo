import 'dart:typed_data';

import '../models/workbook.dart';
import 'csv_reader.dart';
import 'xlsx_reader.dart';

abstract final class SpreadsheetReader() {
  static const maxBytes = 5 * 1024 * 1024;

  /// Lève une FormatException au message lisible quand le fichier est refusé.
  static Workbook read(Uint8List bytes, String fileName) {
    if (bytes.isEmpty) throw const FormatException('Le fichier est vide.');
    if (bytes.length > maxBytes) {
      throw const FormatException('Le fichier dépasse 5 Mo.');
    }
    final name = fileName.toLowerCase();
    if (name.endsWith('.xlsx')) return XlsxReader.read(bytes);
    if (name.endsWith('.csv')) return CsvReader.read(bytes);
    throw const FormatException('Choisissez un fichier XLSX ou CSV.');
  }
}

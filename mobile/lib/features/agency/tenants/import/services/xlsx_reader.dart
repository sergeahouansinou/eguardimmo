import 'dart:typed_data';

import '../models/workbook.dart';
import 'zip_entries.dart';

/// Lecteur XLSX minimal : valeurs des cellules (texte partagé, texte en ligne,
/// nombres) de chaque feuille. Les formules ne sont pas évaluées.
abstract final class XlsxReader() {
  static const _invalid = FormatException(
    'Ce fichier n’est pas un classeur XLSX valide.',
  );
  static final _attribute = RegExp(
    r'''([\w:]+)\s*=\s*(?:"([^"]*)"|'([^']*)')''',
  );
  static final _text = RegExp(r'<t\b[^>]*>(.*?)</t>', dotAll: true);

  static Workbook read(Uint8List bytes) {
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
      throw _invalid;
    }
    final zip = ZipEntries.open(bytes);
    if (!zip.has('xl/workbook.xml')) throw _invalid;
    final targets = _targets(zip);
    final strings = zip.has('xl/sharedStrings.xml')
        ? _sharedStrings(zip.text('xl/sharedStrings.xml'))
        : const <String>[];
    final sheets = <WorkbookSheet>[];
    for (final tag in RegExp(
      r'<sheet\b[^>]*?/?>',
    ).allMatches(zip.text('xl/workbook.xml'))) {
      final attributes = _attributes(tag.group(0)!);
      final name = attributes['name'];
      final path = targets[attributes['r:id']];
      if (name == null || path == null || !zip.has(path)) continue;
      sheets.add(
        WorkbookSheet(_unescape(name), _rows(zip.text(path), strings)),
      );
    }
    if (sheets.isEmpty) throw _invalid;
    return Workbook(sheets);
  }

  static Map<String, String> _targets(ZipEntries zip) {
    if (!zip.has('xl/_rels/workbook.xml.rels')) throw _invalid;
    final result = <String, String>{};
    for (final tag in RegExp(
      r'<Relationship\b[^>]*?/?>',
    ).allMatches(zip.text('xl/_rels/workbook.xml.rels'))) {
      final attributes = _attributes(tag.group(0)!);
      final id = attributes['Id'];
      final target = attributes['Target'];
      if (id == null || target == null) continue;
      result[id] = target.startsWith('/') ? target.substring(1) : 'xl/$target';
    }
    return result;
  }

  static Map<String, String> _attributes(String tag) => {
    for (final match in _attribute.allMatches(tag))
      match.group(1)!: match.group(2) ?? match.group(3) ?? '',
  };

  static List<String> _sharedStrings(String xml) => [
    for (final item in RegExp(
      r'<si\b[^>]*?(?:/>|>(.*?)</si>)',
      dotAll: true,
    ).allMatches(xml))
      _joined(item.group(1) ?? ''),
  ];

  static String _joined(String xml) =>
      _unescape(_text.allMatches(xml).map((match) => match.group(1)!).join());

  static List<List<String>> _rows(String xml, List<String> strings) {
    final rows = <List<String>>[];
    var sequence = 0;
    for (final row in RegExp(
      r'<row\b([^>]*?)(?:/>|>(.*?)</row>)',
      dotAll: true,
    ).allMatches(xml)) {
      sequence++;
      final given = int.tryParse(_attributes(row.group(1)!)['r'] ?? '');
      final index = (given ?? sequence) - 1;
      if (index < 0 || index >= Workbook.maxRows) {
        throw const FormatException('Le fichier dépasse 20 000 lignes.');
      }
      while (rows.length <= index) {
        rows.add(<String>[]);
      }
      var next = 0;
      for (final cell in RegExp(
        r'<c\b([^>]*?)(?:/>|>(.*?)</c>)',
        dotAll: true,
      ).allMatches(row.group(2) ?? '')) {
        final attributes = _attributes(cell.group(1)!);
        final column = _column(attributes['r']) ?? next;
        next = column + 1;
        if (column > 200) continue;
        final value = _value(attributes['t'], cell.group(2) ?? '', strings);
        final cells = rows[index];
        while (cells.length <= column) {
          cells.add('');
        }
        cells[column] = value;
      }
    }
    return rows;
  }

  static String _value(String? type, String body, List<String> strings) {
    if (type == 'inlineStr') return _joined(body);
    final raw = RegExp(
      r'<v\b[^>]*>(.*?)</v>',
      dotAll: true,
    ).firstMatch(body)?.group(1);
    if (raw == null) return '';
    final value = _unescape(raw);
    return switch (type) {
      's' => switch (int.tryParse(value)) {
        final int index when index >= 0 && index < strings.length =>
          strings[index],
        _ => '',
      },
      'b' => value == '1' ? 'VRAI' : 'FAUX',
      'str' || 'e' => value,
      _ => _number(value),
    };
  }

  static String _number(String value) {
    final plain = RegExp(r'^-?\d+(\.\d+)?[eE][+-]?\d+$');
    if (!plain.hasMatch(value)) return value;
    final parsed = double.tryParse(value);
    if (parsed == null || parsed.abs() >= 1e15 || parsed != parsed.truncate()) {
      return value;
    }
    return parsed.truncate().toString();
  }

  static int? _column(String? reference) {
    if (reference == null) return null;
    final letters = RegExp(r'^[A-Za-z]+').firstMatch(reference)?.group(0);
    if (letters == null) return null;
    var index = 0;
    for (final unit in letters.toUpperCase().codeUnits) {
      index = index * 26 + (unit - 64);
    }
    return index - 1;
  }

  static String _unescape(String text) => text.replaceAllMapped(
    RegExp(r'&(#x[0-9a-fA-F]+|#\d+|amp|lt|gt|quot|apos);'),
    (match) {
      final code = match.group(1)!;
      return switch (code) {
        'amp' => '&',
        'lt' => '<',
        'gt' => '>',
        'quot' => '"',
        'apos' => "'",
        _ => _character(code),
      };
    },
  );

  static String _character(String code) {
    final value = code.startsWith('#x')
        ? int.tryParse(code.substring(2), radix: 16)
        : int.tryParse(code.substring(1));
    if (value == null || value < 0 || value > 0x10FFFF) return '';
    return String.fromCharCode(value);
  }
}

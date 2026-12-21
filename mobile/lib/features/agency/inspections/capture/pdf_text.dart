/// Texte d'un PDF : encodage WinAnsi (accents français) et largeurs de
/// Helvetica pour couper les lignes. Un caractère hors de la table devient `?`.
abstract final class PdfText() {
  static const _widths = <int>[
    278,
    278,
    355,
    556,
    556,
    889,
    667,
    191,
    333,
    333,
    389,
    584,
    278,
    333,
    278,
    278,
    556,
    556,
    556,
    556,
    556,
    556,
    556,
    556,
    556,
    556,
    278,
    278,
    584,
    584,
    584,
    556,
    1015,
    667,
    667,
    722,
    722,
    667,
    611,
    778,
    722,
    278,
    500,
    667,
    556,
    833,
    722,
    778,
    667,
    778,
    722,
    667,
    611,
    722,
    667,
    944,
    667,
    667,
    611,
    278,
    278,
    278,
    469,
    556,
    333,
    556,
    556,
    500,
    556,
    556,
    278,
    556,
    556,
    222,
    222,
    500,
    222,
    833,
    556,
    556,
    556,
    556,
    333,
    500,
    278,
    556,
    500,
    722,
    500,
    500,
    500,
    334,
    260,
    334,
    584,
  ];

  static const _special = <int, int>{
    0x20AC: 0x80,
    0x201A: 0x82,
    0x2026: 0x85,
    0x2018: 0x91,
    0x2019: 0x92,
    0x201C: 0x93,
    0x201D: 0x94,
    0x2022: 0x95,
    0x2013: 0x96,
    0x2014: 0x97,
    0x0152: 0x8C,
    0x0153: 0x9C,
  };

  static const _accents =
      'àâäáãåçéèêëíìîïñóòôöõúùûüýÿÀÂÄÁÃÅÇÉÈÊËÍÌÎÏÑÓÒÔÖÕÚÙÛÜÝ';
  static const _bases = 'aaaaaaceeeeiiiinooooouuuuyyAAAAAACEEEEIIIINOOOOOUUUUY';

  static int code(int rune) {
    if (rune == 0x00A0) return 0x20;
    if (rune >= 0x20 && rune <= 0x7E) return rune;
    if (rune >= 0xA1 && rune <= 0xFF) return rune;
    return _special[rune] ?? 0x3F;
  }

  static List<int> encode(String text) => [
    for (final rune in text.runes) code(rune),
  ];

  static String hex(String text) =>
      '<${encode(text).map((c) => c.toRadixString(16).padLeft(2, '0')).join()}>';

  static double width(String text, double size, {bool bold = false}) {
    var total = 0;
    for (final rune in text.runes) {
      total += _glyph(rune);
    }
    return total * size / 1000 * (bold ? 1.07 : 1);
  }

  static int _glyph(int rune) {
    if (rune >= 0x20 && rune <= 0x7E) return _widths[rune - 0x20];
    final index = _accents.indexOf(String.fromCharCode(rune));
    if (index >= 0) return _glyph(_bases.codeUnitAt(index));
    if (rune == 0x0153) return 889;
    if (rune == 0x0152) return 944;
    return 556;
  }

  static List<String> wrap(
    String text,
    double size,
    double maxWidth, {
    bool bold = false,
  }) {
    final lines = <String>[];
    for (final paragraph in text.split('\n')) {
      var line = '';
      for (final word in paragraph.split(RegExp(r'\s+'))) {
        if (word.isEmpty) continue;
        for (final piece in _breakLong(word, size, maxWidth, bold)) {
          final candidate = line.isEmpty ? piece : '$line $piece';
          if (line.isEmpty || width(candidate, size, bold: bold) <= maxWidth) {
            line = candidate;
          } else {
            lines.add(line);
            line = piece;
          }
        }
      }
      lines.add(line);
    }
    return lines;
  }

  static List<String> _breakLong(
    String word,
    double size,
    double maxWidth,
    bool bold,
  ) {
    if (width(word, size, bold: bold) <= maxWidth) return [word];
    final pieces = <String>[];
    var piece = '';
    for (final rune in word.runes) {
      final next = piece + String.fromCharCode(rune);
      if (piece.isNotEmpty && width(next, size, bold: bold) > maxWidth) {
        pieces.add(piece);
        piece = String.fromCharCode(rune);
      } else {
        piece = next;
      }
    }
    if (piece.isNotEmpty) pieces.add(piece);
    return pieces;
  }
}

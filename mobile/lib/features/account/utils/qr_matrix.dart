import 'dart:convert';

/// Code QR (ISO 18004) en mode octets, niveau de correction M, versions 1 à
/// 10 (jusqu'à 213 octets) : de quoi coder une URI `otpauth://`. Le calcul est
/// local, le texte n'est jamais envoyé nulle part.
abstract final class QrMatrix() {
  static const maxBytes = 213;

  /// Modules du code (vrai = sombre), sans zone de silence ; null si [text]
  /// dépasse [maxBytes] octets.
  static List<List<bool>>? encode(String text, {int? mask}) {
    final data = utf8.encode(text);
    final version = _versions.indexWhere((v) => v.capacity >= data.length);
    if (version < 0) return null;
    final spec = _versions[version];
    final codewords = _interleave(spec, _dataCodewords(spec, data));
    final size = 17 + 4 * spec.number;
    final base = _Canvas(size, spec.number);
    base.placeFunctionPatterns();
    base.placeData(codewords);
    List<List<bool>>? bestModules;
    var bestPenalty = 1 << 30;
    for (var m = mask ?? 0; m < (mask == null ? 8 : mask + 1); m++) {
      final candidate = base.masked(m);
      final penalty = _penalty(candidate);
      if (penalty < bestPenalty) {
        bestPenalty = penalty;
        bestModules = candidate;
      }
    }
    return bestModules;
  }

  static List<int> _dataCodewords(_Version spec, List<int> data) {
    final bits = <int>[];
    void put(int value, int length) {
      for (var i = length - 1; i >= 0; i--) {
        bits.add((value >> i) & 1);
      }
    }

    put(0x4, 4);
    put(data.length, spec.number <= 9 ? 8 : 16);
    for (final byte in data) {
      put(byte, 8);
    }
    final capacityBits = spec.dataCodewords * 8;
    for (var i = 0; i < 4 && bits.length < capacityBits; i++) {
      bits.add(0);
    }
    while (bits.length % 8 != 0) {
      bits.add(0);
    }
    final bytes = <int>[
      for (var i = 0; i < bits.length; i += 8)
        bits.sublist(i, i + 8).fold<int>(0, (a, b) => (a << 1) | b),
    ];
    for (
      var pad = 0xEC;
      bytes.length < spec.dataCodewords;
      pad ^= 0xEC ^ 0x11
    ) {
      bytes.add(pad);
    }
    return bytes;
  }

  static List<int> _interleave(_Version spec, List<int> data) {
    final blocks = <List<int>>[];
    var offset = 0;
    for (final (count, size) in spec.groups) {
      for (var i = 0; i < count; i++) {
        blocks.add(data.sublist(offset, offset + size));
        offset += size;
      }
    }
    final ecBlocks = [for (final b in blocks) _reedSolomon(b, spec.ecPerBlock)];
    final out = <int>[];
    final longest = blocks.map((b) => b.length).reduce((a, b) => a > b ? a : b);
    for (var i = 0; i < longest; i++) {
      for (final block in blocks) {
        if (i < block.length) out.add(block[i]);
      }
    }
    for (var i = 0; i < spec.ecPerBlock; i++) {
      for (final block in ecBlocks) {
        out.add(block[i]);
      }
    }
    return out;
  }

  static final List<int> _exp = List<int>.filled(512, 0);
  static final List<int> _log = List<int>.filled(256, 0);
  static bool _tablesReady = false;

  static void _tables() {
    if (_tablesReady) return;
    var x = 1;
    for (var i = 0; i < 255; i++) {
      _exp[i] = x;
      _log[x] = i;
      x <<= 1;
      if (x & 0x100 != 0) x ^= 0x11D;
    }
    for (var i = 255; i < 512; i++) {
      _exp[i] = _exp[i - 255];
    }
    _tablesReady = true;
  }

  static int _mul(int a, int b) =>
      a == 0 || b == 0 ? 0 : _exp[_log[a] + _log[b]];

  static List<int> _reedSolomon(List<int> data, int degree) {
    _tables();
    var generator = <int>[1];
    for (var i = 0; i < degree; i++) {
      final next = List<int>.filled(generator.length + 1, 0);
      for (var j = 0; j < generator.length; j++) {
        next[j] ^= generator[j];
        next[j + 1] ^= _mul(generator[j], _exp[i]);
      }
      generator = next;
    }
    final remainder = List<int>.filled(degree, 0, growable: true);
    for (final byte in data) {
      final factor = byte ^ remainder[0];
      remainder.removeAt(0);
      remainder.add(0);
      for (var i = 0; i < degree; i++) {
        remainder[i] ^= _mul(generator[i + 1], factor);
      }
    }
    return remainder;
  }

  static int _penalty(List<List<bool>> m) {
    final n = m.length;
    var score = 0;
    for (var pass = 0; pass < 2; pass++) {
      for (var a = 0; a < n; a++) {
        var run = 1;
        for (var b = 1; b < n; b++) {
          final same = pass == 0
              ? m[a][b] == m[a][b - 1]
              : m[b][a] == m[b - 1][a];
          if (same) {
            run++;
          } else {
            if (run >= 5) score += run - 2;
            run = 1;
          }
        }
        if (run >= 5) score += run - 2;
      }
    }
    for (var r = 0; r < n - 1; r++) {
      for (var c = 0; c < n - 1; c++) {
        final v = m[r][c];
        if (v == m[r][c + 1] && v == m[r + 1][c] && v == m[r + 1][c + 1]) {
          score += 3;
        }
      }
    }
    const pattern = [true, false, true, true, true, false, true];
    bool at(int pass, int a, int b) => pass == 0 ? m[a][b] : m[b][a];
    for (var pass = 0; pass < 2; pass++) {
      for (var a = 0; a < n; a++) {
        for (var b = 0; b + 6 < n; b++) {
          var hit = true;
          for (var k = 0; k < 7 && hit; k++) {
            hit = at(pass, a, b + k) == pattern[k];
          }
          if (!hit) continue;
          final before = b >= 4 && !_any(pass, m, a, b - 4, b);
          final after = b + 11 <= n && !_any(pass, m, a, b + 7, b + 11);
          if (before || after) score += 40;
        }
      }
    }
    var dark = 0;
    for (final row in m) {
      for (final v in row) {
        if (v) dark++;
      }
    }
    final percent = dark * 100 / (n * n);
    score += ((percent - 50).abs() / 5).floor() * 10;
    return score;
  }

  static bool _any(int pass, List<List<bool>> m, int a, int from, int to) {
    for (var k = from; k < to; k++) {
      if (pass == 0 ? m[a][k] : m[k][a]) return true;
    }
    return false;
  }

  static const List<_Version> _versions = [
    _Version(1, 26, 10, [(1, 16)]),
    _Version(2, 44, 16, [(1, 28)]),
    _Version(3, 70, 26, [(1, 44)]),
    _Version(4, 100, 18, [(2, 32)]),
    _Version(5, 134, 24, [(2, 43)]),
    _Version(6, 172, 16, [(4, 27)]),
    _Version(7, 196, 18, [(4, 31)]),
    _Version(8, 242, 22, [(2, 38), (2, 39)]),
    _Version(9, 292, 22, [(3, 36), (2, 37)]),
    _Version(10, 346, 26, [(4, 43), (1, 44)]),
  ];

  static const Map<int, List<int>> _alignment = {
    2: [6, 18],
    3: [6, 22],
    4: [6, 26],
    5: [6, 30],
    6: [6, 34],
    7: [6, 22, 38],
    8: [6, 24, 42],
    9: [6, 26, 46],
    10: [6, 28, 50],
  };
}

class const _Version(
  final int number,
  final int totalCodewords,
  final int ecPerBlock,
  final List<(int, int)> groups,
) {
  int get dataCodewords => groups.fold<int>(0, (sum, g) => sum + g.$1 * g.$2);

  int get capacity => dataCodewords - 2 - (number <= 9 ? 0 : 1);
}

class _Canvas(final int size, final int version) {
  late final List<List<bool>> _modules = [
    for (var i = 0; i < size; i++) List<bool>.filled(size, false),
  ];
  late final List<List<bool>> _reserved = [
    for (var i = 0; i < size; i++) List<bool>.filled(size, false),
  ];

  void _set(int r, int c, bool value, {bool reserve = true}) {
    if (r < 0 || c < 0 || r >= size || c >= size) return;
    _modules[r][c] = value;
    if (reserve) _reserved[r][c] = true;
  }

  void placeFunctionPatterns() {
    for (final (r, c) in [(0, 0), (0, size - 7), (size - 7, 0)]) {
      for (var dr = -1; dr <= 7; dr++) {
        for (var dc = -1; dc <= 7; dc++) {
          final inside = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
          final ring = dr == 0 || dr == 6 || dc == 0 || dc == 6;
          final core = dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4;
          _set(r + dr, c + dc, inside && (ring || core));
        }
      }
    }
    for (var i = 8; i < size - 8; i++) {
      _set(6, i, i.isEven);
      _set(i, 6, i.isEven);
    }
    final positions = QrMatrix._alignment[version] ?? const <int>[];
    for (final r in positions) {
      for (final c in positions) {
        final onFinder =
            (r == 6 && c == 6) ||
            (r == 6 && c == positions.last) ||
            (r == positions.last && c == 6);
        if (onFinder) continue;
        for (var dr = -2; dr <= 2; dr++) {
          for (var dc = -2; dc <= 2; dc++) {
            final edge = dr.abs() == 2 || dc.abs() == 2;
            _set(r + dr, c + dc, edge || (dr == 0 && dc == 0));
          }
        }
      }
    }
    _set(size - 8, 8, true);
    for (var i = 0; i < 9; i++) {
      if (i == 6) continue;
      _set(8, i, false);
      _set(i, 8, false);
    }
    for (var i = 0; i < 8; i++) {
      _set(8, size - 1 - i, false);
      _set(size - 1 - i, 8, false);
    }
    _set(size - 8, 8, true);
    if (version >= 7) {
      for (var i = 0; i < 6; i++) {
        for (var j = 0; j < 3; j++) {
          _set(i, size - 11 + j, false);
          _set(size - 11 + j, i, false);
        }
      }
    }
  }

  void placeData(List<int> codewords) {
    final bits = <bool>[
      for (final word in codewords)
        for (var i = 7; i >= 0; i--) (word >> i) & 1 == 1,
    ];
    var index = 0;
    var upward = true;
    for (var right = size - 1; right >= 1; right -= 2) {
      if (right == 6) right = 5;
      for (var step = 0; step < size; step++) {
        final r = upward ? size - 1 - step : step;
        for (var dc = 0; dc < 2; dc++) {
          final c = right - dc;
          if (_reserved[r][c]) continue;
          _modules[r][c] = index < bits.length && bits[index];
          index++;
        }
      }
      upward = !upward;
    }
  }

  List<List<bool>> masked(int mask) {
    final out = [
      for (final row in _modules) [...row],
    ];
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (_reserved[r][c]) continue;
        final flip = switch (mask) {
          0 => (r + c) % 2 == 0,
          1 => r % 2 == 0,
          2 => c % 3 == 0,
          3 => (r + c) % 3 == 0,
          4 => (r ~/ 2 + c ~/ 3) % 2 == 0,
          5 => (r * c) % 2 + (r * c) % 3 == 0,
          6 => ((r * c) % 2 + (r * c) % 3) % 2 == 0,
          _ => ((r + c) % 2 + (r * c) % 3) % 2 == 0,
        };
        if (flip) out[r][c] = !out[r][c];
      }
    }
    _writeFormat(out, mask);
    if (version >= 7) _writeVersion(out);
    return out;
  }

  void _writeFormat(List<List<bool>> m, int mask) {
    final data = mask;
    var rem = data;
    for (var i = 0; i < 10; i++) {
      rem = (rem << 1) ^ ((rem >> 9) * 0x537);
    }
    final bits = ((data << 10) | rem) ^ 0x5412;
    bool bit(int i) => (bits >> i) & 1 == 1;
    for (var i = 0; i <= 5; i++) {
      m[i][8] = bit(i);
    }
    m[7][8] = bit(6);
    m[8][8] = bit(7);
    m[8][7] = bit(8);
    for (var i = 9; i < 15; i++) {
      m[8][14 - i] = bit(i);
    }
    for (var i = 0; i < 8; i++) {
      m[8][size - 1 - i] = bit(i);
    }
    for (var i = 8; i < 15; i++) {
      m[size - 15 + i][8] = bit(i);
    }
    m[size - 8][8] = true;
  }

  void _writeVersion(List<List<bool>> m) {
    var rem = version;
    for (var i = 0; i < 12; i++) {
      rem = (rem << 1) ^ ((rem >> 11) * 0x1F25);
    }
    final bits = (version << 12) | rem;
    for (var i = 0; i < 18; i++) {
      final on = (bits >> i) & 1 == 1;
      final a = size - 11 + i % 3;
      final b = i ~/ 3;
      m[b][a] = on;
      m[a][b] = on;
    }
  }
}

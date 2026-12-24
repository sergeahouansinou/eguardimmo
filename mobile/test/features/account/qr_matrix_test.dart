import 'package:eguardimmo/features/account/utils/qr_matrix.dart';
import 'package:flutter_test/flutter_test.dart';

const _otpauth =
    'otpauth://totp/eGuardImmo:jeanne%40exemple.fr?secret=JBSWY3DPEHPK3PXP&issuer=eGuardImmo';

const _versionOne = [
  '#######.#..#..#######',
  '#.....#.#####.#.....#',
  '#.###.#...#.#.#.###.#',
  '#.###.#.##.##.#.###.#',
  '#.###.#..###..#.###.#',
  '#.....#..#.##.#.....#',
  '#######.#.#.#.#######',
  '........##.##........',
  '#.##.###..###.#..#.##',
  '.#.##..#.#.####..#...',
  '##..###.##.#.....##.#',
  '#.##.#.....#..#####..',
  '#..####..#..#..#..#..',
  '........#.##..#..#..#',
  '#######.#..##..#.#...',
  '#.....#.##.....##.##.',
  '#.###.#..##.#####...#',
  '#.###.#.####..######.',
  '#.###.#.#.#.#.##.....',
  '#.....#...#..#.#..#.#',
  '#######.#....#..#....',
];

int _digest(List<List<bool>> matrix) {
  var hash = 17;
  for (final row in matrix) {
    for (final dark in row) {
      hash = (hash * 31 + (dark ? 1 : 2)) & 0x3fffffff;
    }
  }
  return hash;
}

void main() {
  test('version 1 identique à la référence du paquet qr (masque 3)', () {
    final matrix = QrMatrix.encode('A', mask: 3)!;
    final rows = [
      for (final row in matrix) row.map((dark) => dark ? '#' : '.').join(),
    ];
    expect(rows, _versionOne);
  });

  test('une URI otpauth tient en version 6 et reprend la référence', () {
    final matrix = QrMatrix.encode(_otpauth, mask: 5)!;
    expect(matrix.length, 41);
    expect(_digest(matrix), 191677572);
  });

  test('le choix automatique du masque produit un code carré valide', () {
    final matrix = QrMatrix.encode(_otpauth)!;
    expect(matrix.length, 41);
    for (final row in matrix) {
      expect(row.length, 41);
    }
    expect(matrix[6][8], isTrue);
    expect(matrix[8][6], isTrue);
    expect(matrix[6][9], isFalse);
    expect(matrix[41 - 8][8], isTrue);
  });

  test('au-delà de 213 octets le code n’est pas produit', () {
    expect(QrMatrix.encode('x' * QrMatrix.maxBytes), isNotNull);
    expect(QrMatrix.encode('x' * (QrMatrix.maxBytes + 1)), isNull);
  });

  test('les huit masques donnent des codes différents', () {
    final digests = {
      for (var mask = 0; mask < 8; mask++)
        _digest(QrMatrix.encode(_otpauth, mask: mask)!),
    };
    expect(digests, hasLength(8));
  });
}

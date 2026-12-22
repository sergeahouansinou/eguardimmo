import 'dart:io';
import 'dart:typed_data';

import 'package:eguardimmo/features/agency/shared/planche/planche_icons.dart';
import 'package:flutter_test/flutter_test.dart';

Set<int> _cmapCodepoints(Uint8List data) {
  final view = ByteData.sublistView(data);
  final tables = view.getUint16(4);
  var cmapOffset = -1;
  for (var i = 0; i < tables; i++) {
    final entry = 12 + i * 16;
    final tag = String.fromCharCodes(data.sublist(entry, entry + 4));
    if (tag == 'cmap') cmapOffset = view.getUint32(entry + 8);
  }
  expect(cmapOffset, greaterThan(0));
  final subtables = view.getUint16(cmapOffset + 2);
  final codes = <int>{};
  for (var i = 0; i < subtables; i++) {
    final offset = cmapOffset + view.getUint32(cmapOffset + 4 + i * 8 + 4);
    if (view.getUint16(offset) != 4) continue;
    final segX2 = view.getUint16(offset + 6);
    final seg = segX2 ~/ 2;
    final ends = offset + 14;
    final starts = ends + segX2 + 2;
    for (var s = 0; s < seg; s++) {
      final end = view.getUint16(ends + s * 2);
      final start = view.getUint16(starts + s * 2);
      if (start == 0xFFFF) continue;
      for (var c = start; c <= end; c++) {
        codes.add(c);
      }
    }
  }
  return codes;
}

void main() {
  test('chaque glyphe de PlancheIcons existe dans la police AuthIcons', () {
    final font = File('assets/fonts/AuthIcons.ttf').readAsBytesSync();
    final present = _cmapCodepoints(font);
    expect(present.length, greaterThan(200));
    final missing = [
      for (final icon in PlancheIcons.all)
        if (!present.contains(icon.codePoint)) icon.codePoint.toRadixString(16),
    ];
    expect(missing, isEmpty);
  });

  test('aucun doublon dans la table', () {
    final codes = PlancheIcons.all.map((icon) => icon.codePoint).toList();
    expect(codes.toSet().length, codes.length);
  });

  test('la table couvre les 92 codes relevés dans les planches 104 à 138', () {
    expect(PlancheIcons.all.length, 92);
  });
}

import 'dart:convert';

import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/journal_line.dart';
import 'package:eguardimmo/features/agency/money/accounting/support/lines_csv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'accounting_fixtures.dart';

void main() {
  group('montants', () {
    test('euro : virgule décimale depuis les entiers, zéros conservés', () {
      expect(LinesCsv.amount(const Money(70000, 'EUR')), '700,00');
      expect(LinesCsv.amount(const Money(5, 'EUR')), '0,05');
      expect(LinesCsv.amount(const Money(-12345, 'EUR')), '-123,45');
    });

    test('franc CFA : aucune décimale', () {
      expect(LinesCsv.amount(const Money(150000, 'XOF')), '150000');
      expect(LinesCsv.amount(const Money(-250, 'XOF')), '-250');
    });
  });

  group('cellules', () {
    test('séparateur, guillemets et retours à la ligne sont protégés', () {
      expect(LinesCsv.field('a;b'), '"a;b"');
      expect(LinesCsv.field('dit "oui"'), '"dit ""oui"""');
      expect(LinesCsv.field('ligne\nsuite'), 'ligne suite');
      expect(LinesCsv.field('simple'), 'simple');
    });

    test('un libellé qui ressemble à une formule est neutralisé', () {
      for (final risky in ['=1+1', '+33', '-5', '@SOMME(A1)']) {
        expect(LinesCsv.field(risky), "'$risky");
        expect(LinesCsv.field(' $risky'), "'$risky");
        expect(LinesCsv.field('\n$risky'), "'$risky");
      }
    });
  });

  test('fichier : BOM UTF-8, en-tête, CRLF et lignes du serveur', () {
    final lines = [
      JournalLine.fromJson(journalLine(balance: 70000)),
      JournalLine.fromJson(
        journalLine(
          id: lineB,
          label: '=SOMME(A1)',
          debit: 0,
          credit: 35000,
          match: {'id': matchId, 'code': 'A0001'},
          party: {'id': partyId, 'name': null},
        ),
      ),
    ];
    final bytes = LinesCsv.encode(lines);
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    final text = utf8.decode(bytes.skip(3).toList());
    final rows = text.split('\r\n');
    expect(rows.first, LinesCsv.header.join(';'));
    expect(rows[1], contains('2026-12-01;Loyers;RENT-2026-000001'));
    expect(rows[1], contains(';700,00;;700,00;'));
    expect(rows[2], contains(";'=SOMME(A1);;350,00;;A0001;"));
    expect(text.endsWith('\r\n'), isTrue);
  });
}

import 'dart:convert';
import 'dart:typed_data';

import '../../../../../core/models/money.dart';
import '../../../../../core/utils/formatters.dart';
import '../models/accounting_labels.dart';
import '../models/journal_line.dart';

/// CSV des lignes de journal : séparateur « ; », fin de ligne CRLF, BOM UTF-8
/// pour Excel, montants écrits depuis les entiers (jamais de flottant).
abstract final class LinesCsv() {
  static const header = [
    'Date',
    'Journal',
    'Pièce',
    'Compte',
    'Tiers',
    'Libellé',
    'Débit',
    'Crédit',
    'Solde',
    'Lettrage',
    'Contre-passation',
  ];

  static const _formulaStarts = {'=', '+', '-', '@', '\t', '\r'};

  static const _amountColumns = {6, 7, 8};

  static String field(String value) {
    final flat = value
        .replaceAll(RegExp(r'[\r\n]+'), ' ')
        .replaceFirst(RegExp(r'^\s+'), '');
    final safe = flat.isNotEmpty && _formulaStarts.contains(flat[0])
        ? "'$flat"
        : flat;
    final needsQuotes = safe.contains(RegExp(r'[;"\r\n]'));
    return needsQuotes ? '"${safe.replaceAll('"', '""')}"' : safe;
  }

  static String amount(Money money) {
    final decimals = Formatters.decimalsFor(money.currency);
    final sign = money.minor < 0 ? '-' : '';
    final absolute = money.minor.abs();
    if (decimals == 0) return '$sign$absolute';
    var factor = 1;
    for (var i = 0; i < decimals; i++) {
      factor *= 10;
    }
    final fraction = (absolute % factor).toString().padLeft(decimals, '0');
    return '$sign${absolute ~/ factor},$fraction';
  }

  static List<String> row(JournalLine line) => [
    Formatters.isoDate(line.date),
    AccountingLabels.journal(line.journal),
    line.reference,
    line.account.title,
    line.party?.name ?? '',
    line.label,
    line.debit.isZero ? '' : amount(line.debit),
    line.credit.isZero ? '' : amount(line.credit),
    switch (line.balance) {
      final balance? => amount(balance),
      null => '',
    },
    line.match?.code ?? '',
    line.isReversal ? 'Oui' : '',
  ];

  static String _join(List<String> cells) => [
    for (var i = 0; i < cells.length; i++)
      _amountColumns.contains(i) ? cells[i] : field(cells[i]),
  ].join(';');

  static Uint8List encode(List<JournalLine> lines) {
    final text = [
      header,
      for (final line in lines) row(line),
    ].map((cells) => _join(cells)).join('\r\n');
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('$text\r\n')]);
  }
}

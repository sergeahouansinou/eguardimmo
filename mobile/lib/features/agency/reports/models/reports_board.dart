import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

enum BoardState(final String label, final String key) {
  toGenerate('À produire', 'to_generate'),
  draft('Brouillon', 'draft'),
  generated('Généré', 'generated'),
  published('Publié', 'published');

  static BoardState parse(String value) {
    for (final state in values) {
      if (state.key == value) return state;
    }
    throw FormatException('État de période inconnu : $value');
  }
}

class const BoardReport({
  required final String id,
  required final String? number,
  required final int lockVersion,
  final DateTime? scheduledFor,
  final DateTime? publishedAt,
}) {
  factory BoardReport.fromJson(Map<String, Object?> json) => BoardReport(
    id: Json.string(json, 'id'),
    number: Json.stringOrNull(json, 'number'),
    lockVersion: Json.integer(json, 'lock_version'),
    scheduledFor: Json.dateOrNull(json, 'scheduled_for'),
    publishedAt: Json.dateOrNull(json, 'published_at'),
  );
}

class const BoardRow({
  required final String mandantId,
  required final String mandantName,
  required final int unitCount,
  required final BoardState state,
  required final int receiptsCount,
  final BoardReport? report,
  final Money? collected,
  final Money? fees,
  final Money? net,
}) {
  factory BoardRow.fromJson(Map<String, Object?> json) {
    final mandant = Json.child(json, 'mandant');
    final report = Json.childOrNull(json, 'report');
    return BoardRow(
      mandantId: Json.string(mandant, 'id'),
      mandantName: Json.string(mandant, 'display_name'),
      unitCount: Json.integer(json, 'unit_count'),
      state: BoardState.parse(Json.string(json, 'status')),
      receiptsCount: Json.integer(json, 'receipts_count'),
      report: report == null ? null : BoardReport.fromJson(report),
      collected: Money.fromJsonOrNull(json, 'collected'),
      fees: Money.fromJsonOrNull(json, 'fees'),
      net: Money.fromJsonOrNull(json, 'net'),
    );
  }
}

class const BoardCounts({
  required final int toGenerate,
  required final int draft,
  required final int generated,
  required final int published,
}) {
  factory BoardCounts.fromJson(Map<String, Object?> json) => BoardCounts(
    toGenerate: Json.integer(json, 'to_generate'),
    draft: Json.integer(json, 'draft'),
    generated: Json.integer(json, 'generated'),
    published: Json.integer(json, 'published'),
  );
}

class const ReportsBoard({
  required final DateTime from,
  required final DateTime to,
  required final String currency,
  required final List<BoardRow> rows,
  required final BoardCounts counts,
  final Money? totalCollected,
  final Money? totalFees,
  final Money? totalNet,
}) {
  factory ReportsBoard.fromJson(Map<String, Object?> json) {
    final period = Json.child(json, 'period');
    final totals = Json.child(json, 'totals');
    return ReportsBoard(
      from: Json.day(period, 'from'),
      to: Json.day(period, 'to'),
      currency: Json.string(json, 'currency'),
      rows: [
        for (final entry in Json.list(json['rows'], 'rows'))
          BoardRow.fromJson(Json.object(entry, 'ligne')),
      ],
      counts: BoardCounts.fromJson(Json.child(json, 'counts')),
      totalCollected: Money.fromJsonOrNull(totals, 'collected'),
      totalFees: Money.fromJsonOrNull(totals, 'fees'),
      totalNet: Money.fromJsonOrNull(totals, 'net'),
    );
  }

  List<BoardRow> get toProduce => [
    for (final row in rows)
      if (row.state == BoardState.toGenerate) row,
  ];
}

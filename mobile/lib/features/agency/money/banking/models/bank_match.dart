import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';

class const MatchItem({
  required final String side,
  required final String refId,
  required final Money amount,
}) {
  factory MatchItem.fromJson(Map<String, Object?> json) => MatchItem(
    side: Json.string(json, 'side'),
    refId: Json.string(json, 'ref_id'),
    amount: Money.fromJson(json, 'amount'),
  );

  bool get isStatementLine => side == 'statement_line';
}

class const BankMatch({
  required final String id,
  required final String kind,
  required final List<MatchItem> items,
  final DateTime? createdAt,
  final DateTime? undoneAt,
  final String? undoReason,
}) {
  factory BankMatch.fromJson(Map<String, Object?> json) => BankMatch(
    id: Json.string(json, 'id'),
    kind: Json.string(json, 'kind'),
    createdAt: Json.dateOrNull(json, 'created_at'),
    undoneAt: Json.dateOrNull(json, 'undone_at'),
    undoReason: Json.stringOrNull(json, 'undo_reason'),
    items: [
      for (final item in Json.list(json['items'], 'items'))
        MatchItem.fromJson(Json.object(item, 'élément')),
    ],
  );

  bool get isUndone => undoneAt != null;

  String get kindLabel => switch (kind) {
    'suggested' => 'Suggestion acceptée',
    'manual' => 'Pointage manuel',
    'settled' => 'Règlement comptabilisé',
    _ => kind,
  };
}

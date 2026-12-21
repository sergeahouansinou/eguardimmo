import '../../../../../core/models/money.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import 'owner_funds_enums.dart';

class const PayoutHold({
  required final String id,
  required final String mandantId,
  required final HoldKind kind,
  required final Money? amount,
  required final HoldReason reason,
  required final String? comment,
  required final DateTime? releasedAt,
  required final DateTime? createdAt,
}) {
  factory PayoutHold.fromJson(Map<String, Object?> json) => PayoutHold(
    id: Json.string(json, 'id'),
    mandantId: Json.string(json, 'mandant_party_id'),
    kind: HoldKind.parse(Json.string(json, 'kind')),
    amount: Money.fromJsonOrNull(json, 'amount'),
    reason: HoldReason.parse(Json.string(json, 'reason')),
    comment: Json.stringOrNull(json, 'comment'),
    releasedAt: Json.dateOrNull(json, 'released_at'),
    createdAt: Json.dateOrNull(json, 'created_at'),
  );

  static CursorPage<PayoutHold> page(Object? body) =>
      CursorPages.parse(body, 'retenues', PayoutHold.fromJson);

  bool get isActive => releasedAt == null;
}

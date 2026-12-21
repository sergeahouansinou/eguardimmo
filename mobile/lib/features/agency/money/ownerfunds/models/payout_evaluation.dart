import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'owner_funds_enums.dart';

/// État du compte d'un mandant : ce que le serveur juge reversible.
class const PayoutEvaluation({
  required final String mandantId,
  required final Money payable,
  required final Money inTransit,
  required final Money calledNotCollected,
  required final Money feesDue,
  required final Money feesEstimated,
  required final Money reserve,
  required final bool fullHold,
  required final Money net,
  required final String? bankLast4,
  required final ExclusionReason? exclusionReason,
}) {
  factory PayoutEvaluation.fromJson(Map<String, Object?> json) =>
      PayoutEvaluation(
        mandantId: Json.string(json, 'mandant_party_id'),
        payable: Money.fromJson(json, 'payable'),
        inTransit: Money.fromJson(json, 'in_transit'),
        calledNotCollected: Money.fromJson(json, 'called_not_collected'),
        feesDue: Money.fromJson(json, 'fees_due'),
        feesEstimated: Money.fromJson(json, 'fees_estimated'),
        reserve: Money.fromJson(json, 'reserve'),
        fullHold: Json.boolean(json, 'full_hold'),
        net: Money.fromJson(json, 'net_payable'),
        bankLast4: Json.stringOrNull(json, 'bank_last4'),
        exclusionReason: ExclusionReason.parseOrNull(
          Json.stringOrNull(json, 'exclusion_reason'),
        ),
      );

  bool get isReversible => exclusionReason == null;
}

class const PayoutPreview({
  required final List<PayoutEvaluation> accounts,
  required final int limit,
  required final bool truncated,
}) {
  factory PayoutPreview.fromJson(Object? body) {
    final root = Json.object(body, 'aperçu');
    final meta = Json.child(root, 'meta');
    return PayoutPreview(
      accounts: [
        for (final entry in Json.dataList(root, 'aperçu'))
          PayoutEvaluation.fromJson(Json.object(entry, 'compte')),
      ],
      limit: Json.integer(meta, 'limit'),
      truncated: Json.boolean(meta, 'truncated'),
    );
  }
}

import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

class const TerminationLease({
  required final String reference,
  required final List<String> tenants,
  required final Money overdue,
  required final Money depositHeld,
}) {
  factory TerminationLease.fromJson(Map<String, Object?> json) =>
      TerminationLease(
        reference: Json.string(json, 'reference'),
        tenants: [
          for (final tenant in Json.list(json['tenants'], 'locataires'))
            Json.string(Json.object(tenant, 'locataire'), 'display_name'),
        ],
        overdue: Money.fromJson(json, 'overdue'),
        depositHeld: Money.fromJson(json, 'deposit_held'),
      );
}

/// Aperçu de la clôture calculé par le serveur : l'application n'en déduit rien.
class const TerminationPreview({
  required final int noticeMonths,
  required final DateTime noticeGivenOn,
  required final DateTime earliestEffectiveOn,
  required final DateTime effectiveOn,
  required final DateTime? finalPayoutOn,
  required final List<TerminationLease> leases,
  required final Money overdue,
  required final Money depositsHeld,
  required final Money? payable,
  required final int pendingPayouts,
}) {
  factory TerminationPreview.fromJson(Map<String, Object?> json) {
    final totals = Json.child(json, 'totals');
    return TerminationPreview(
      noticeMonths: Json.integer(json, 'notice_months'),
      noticeGivenOn: Json.day(json, 'notice_given_on'),
      earliestEffectiveOn: Json.day(json, 'earliest_effective_on'),
      effectiveOn: Json.day(json, 'effective_on'),
      finalPayoutOn: json['final_payout_on'] == null
          ? null
          : Json.day(json, 'final_payout_on'),
      leases: [
        for (final lease in Json.list(json['leases'], 'baux'))
          TerminationLease.fromJson(Json.object(lease, 'bail')),
      ],
      overdue: Money.fromJson(totals, 'overdue'),
      depositsHeld: Money.fromJson(totals, 'deposits_held'),
      payable: Money.fromJsonOrNull(json, 'payable'),
      pendingPayouts: Json.list(json['pending_payouts'], 'reversements').length,
    );
  }
}

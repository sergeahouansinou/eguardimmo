import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import 'owner_funds_enums.dart';

/// Demande de changement du compte de reversement d'un mandant.
class const PayoutAccountRequest({
  required final String id,
  required final String mandantId,
  required final RequestStatus status,
  required final String? bankLast4,
  required final String? holderName,
  required final bool hasProof,
  required final DateTime? decidedAt,
  required final String? rejectReason,
  required final int lockVersion,
  required final DateTime? createdAt,
}) {
  factory PayoutAccountRequest.fromJson(Map<String, Object?> json) =>
      PayoutAccountRequest(
        id: Json.string(json, 'id'),
        mandantId: Json.string(json, 'mandant_party_id'),
        status: RequestStatus.parse(Json.string(json, 'status')),
        bankLast4: Json.stringOrNull(json, 'bank_last4'),
        holderName: Json.stringOrNull(json, 'holder_name'),
        hasProof: json['proof_file_id'] != null,
        decidedAt: Json.dateOrNull(json, 'decided_at'),
        rejectReason: Json.stringOrNull(json, 'reject_reason'),
        lockVersion: Json.integer(json, 'lock_version'),
        createdAt: Json.dateOrNull(json, 'created_at'),
      );

  static CursorPage<PayoutAccountRequest> page(Object? body) =>
      CursorPages.parse(body, 'demandes', PayoutAccountRequest.fromJson);

  bool get canDecide => status == RequestStatus.pending;
}

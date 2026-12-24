import '../../../core/services/attachment_picker.dart';
import '../../../core/utils/json_reader.dart';

enum PayoutRequestStatus() {
  awaitingCode,
  pending,
  approved,
  rejected,
  withdrawn,
  expired;

  static PayoutRequestStatus parse(String value) => switch (value) {
    'awaiting_code' => awaitingCode,
    'pending' => pending,
    'approved' => approved,
    'rejected' => rejected,
    'withdrawn' => withdrawn,
    'expired' => expired,
    _ => throw FormatException('Statut de demande inconnu : $value'),
  };

  bool get isLive => this == awaitingCode || this == pending;
}

class const PayoutAccountRequest({
  required final String id,
  required final PayoutRequestStatus status,
  final String? bankLast4,
}) {
  factory PayoutAccountRequest.fromJson(Map<String, Object?> json) =>
      PayoutAccountRequest(
        id: Json.string(json, 'id'),
        status: PayoutRequestStatus.parse(Json.string(json, 'status')),
        bankLast4: Json.stringOrNull(json, 'bank_last4'),
      );
}

class const PayoutAccount({
  required final String accessId,
  required final bool canRequest,
  required final bool contested,
  final String? currentLast4,
  final DateTime? activeSince,
  final DateTime? coolingUntil,
  final PayoutAccountRequest? request,
}) {
  factory PayoutAccount.fromJson(Map<String, Object?> json) {
    final current = Json.childOrNull(json, 'current');
    final request = Json.childOrNull(json, 'request');
    return PayoutAccount(
      accessId: Json.string(json, 'access_id'),
      canRequest: Json.boolean(json, 'can_request'),
      contested: Json.boolean(json, 'contested'),
      currentLast4: current == null
          ? null
          : Json.stringOrNull(current, 'bank_last4'),
      activeSince: current == null || current['active_since'] == null
          ? null
          : Json.day(current, 'active_since'),
      coolingUntil: json['cooling_until'] == null
          ? null
          : Json.day(json, 'cooling_until'),
      request: request == null ? null : PayoutAccountRequest.fromJson(request),
    );
  }

  PayoutAccountRequest? get liveRequest {
    final current = request;
    return current != null && current.status.isLive ? current : null;
  }
}

class const PayoutAccountInput({
  required final String iban,
  required final String holderName,
  required final PickedAttachment proof,
  final String bic = '',
}) {
  static const maxProofBytes = 5 * 1024 * 1024;
  static const proofExtensions = {'pdf', 'jpg', 'jpeg', 'png'};
  static const proofTypes = {'application/pdf', 'image/jpeg', 'image/png'};
  static final RegExp _iban = RegExp(
    r'^FR\d{2}[A-Z0-9]{23}$',
    caseSensitive: false,
  );
  static final RegExp _bic = RegExp(
    r'^[A-Za-z]{6}[A-Za-z0-9]{2}([A-Za-z0-9]{3})?$',
  );

  static String normalizeIban(String value) =>
      value.replaceAll(RegExp(r'\s'), '').toUpperCase();

  static bool isValidIban(String value) => _iban.hasMatch(normalizeIban(value));

  static bool isValidBic(String value) =>
      value.trim().isEmpty || _bic.hasMatch(value.trim());

  String get normalizedIban => normalizeIban(iban);

  String get normalizedBic => bic.trim().toUpperCase();

  String get fingerprint => Object.hash(
    normalizedIban,
    normalizedBic,
    holderName.trim(),
    proof.name,
    Object.hashAll(proof.bytes),
  ).toString();
}

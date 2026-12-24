import '../../../../core/utils/json_reader.dart';
import 'lease_enums.dart';

class const LeaseDocument({
  required final String id,
  required final String leaseId,
  required final String storedFileId,
  required final DocumentKind kind,
  required final DateTime sharedAt,
  final String? partyId,
  final DateTime? revokedAt,
}) {
  factory LeaseDocument.fromJson(Map<String, Object?> json) => LeaseDocument(
    id: Json.string(json, 'id'),
    leaseId: Json.string(json, 'lease_id'),
    partyId: Json.stringOrNull(json, 'party_id'),
    storedFileId: Json.string(json, 'stored_file_id'),
    kind: DocumentKind.parse(Json.string(json, 'kind')),
    sharedAt: Json.date(json, 'shared_at'),
    revokedAt: Json.dateOrNull(json, 'revoked_at'),
  );

  bool get isActive => revokedAt == null;
}

class const NoticeRequest({
  required final String id,
  required final String leaseId,
  required final String partyId,
  required final NoticeRequestStatus status,
  required final String reasonKey,
  required final DateTime requestedDepartureOn,
  required final DateTime earliestDepartureOn,
  required final bool hasProof,
  required final DateTime createdAt,
  final DateTime? receivedOn,
  final String? letterFileId,
  final String? forwardingAddress,
  final DateTime? acknowledgedAt,
  final DateTime? lateFlaggedAt,
  final String? closedOutcome,
}) {
  factory NoticeRequest.fromJson(Map<String, Object?> json) => NoticeRequest(
    id: Json.string(json, 'id'),
    leaseId: Json.string(json, 'lease_id'),
    partyId: Json.string(json, 'party_id'),
    status: NoticeRequestStatus.parse(Json.string(json, 'status')),
    reasonKey: Json.string(json, 'reason_key'),
    requestedDepartureOn: Json.day(json, 'requested_departure_on'),
    earliestDepartureOn: Json.day(json, 'earliest_departure_on'),
    receivedOn: json['received_on'] == null
        ? null
        : Json.day(json, 'received_on'),
    hasProof: Json.boolean(json, 'has_proof'),
    letterFileId: Json.stringOrNull(json, 'letter_file_id'),
    forwardingAddress: Json.stringOrNull(json, 'forwarding_address'),
    acknowledgedAt: Json.dateOrNull(json, 'acknowledged_at'),
    closedOutcome: Json.stringOrNull(json, 'closed_outcome'),
    lateFlaggedAt: Json.dateOrNull(json, 'late_flagged_at'),
    createdAt: Json.date(json, 'created_at'),
  );

  bool get canAcknowledge => status == NoticeRequestStatus.submitted;

  bool get canRecord =>
      status == NoticeRequestStatus.submitted ||
      status == NoticeRequestStatus.acknowledged;
}

class const InsuranceSubmission({
  required final String id,
  required final String leaseId,
  required final String partyId,
  required final String storedFileId,
  required final String insurer,
  required final String policyNumber,
  required final DateTime startsOn,
  required final DateTime endsOn,
  required final InsuranceStatus status,
  required final DateTime createdAt,
  final InsuranceRejection? rejectionReason,
  final String? note,
  final DateTime? decidedAt,
}) {
  factory InsuranceSubmission.fromJson(Map<String, Object?> json) =>
      InsuranceSubmission(
        id: Json.string(json, 'id'),
        leaseId: Json.string(json, 'lease_id'),
        partyId: Json.string(json, 'party_id'),
        storedFileId: Json.string(json, 'stored_file_id'),
        insurer: Json.string(json, 'insurer'),
        policyNumber: Json.string(json, 'policy_number'),
        startsOn: Json.day(json, 'starts_on'),
        endsOn: Json.day(json, 'ends_on'),
        status: InsuranceStatus.parse(Json.string(json, 'status')),
        rejectionReason: json['rejection_reason'] == null
            ? null
            : InsuranceRejection.parse(Json.string(json, 'rejection_reason')),
        note: Json.stringOrNull(json, 'note'),
        decidedAt: Json.dateOrNull(json, 'decided_at'),
        createdAt: Json.date(json, 'created_at'),
      );

  bool get isPending => status == InsuranceStatus.pending;
}

class const InsuranceOverview({
  required final CoverageState coverage,
  required final List<InsuranceSubmission> submissions,
  final DateTime? coverageEndsOn,
}) {
  factory InsuranceOverview.fromJson(Map<String, Object?> json) {
    final coverage = Json.child(json, 'coverage');
    return InsuranceOverview(
      coverage: CoverageState.parse(Json.string(coverage, 'state')),
      coverageEndsOn: coverage['ends_on'] == null
          ? null
          : Json.day(coverage, 'ends_on'),
      submissions: [
        for (final entry in Json.list(json['submissions'], 'submissions'))
          InsuranceSubmission.fromJson(Json.object(entry, 'attestation')),
      ],
    );
  }
}

class const LeaseFollowUp({
  required final List<NoticeRequest> notices,
  required final InsuranceOverview insurance,
}) {}

import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import '../../models/intervention_parts.dart';

class const QuoteApprovalHint({
  required final ApprovalStatus status,
  required final Money ceiling,
  required final DateTime decideBefore,
}) {
  factory QuoteApprovalHint.fromJson(Map<String, Object?> json) =>
      QuoteApprovalHint(
        status: ApprovalStatus.parse(Json.string(json, 'status')),
        ceiling: Money.fromJson(json, 'ceiling_amount'),
        decideBefore: Json.date(json, 'decide_before'),
      );
}

class const QuoteListing({
  required final String id,
  required final String reference,
  required final QuoteStatus status,
  required final String supplierPartyId,
  required final DateTime issuedOn,
  required final Money totalGross,
  final String? interventionId,
  final String? interventionReference,
  final DateTime? validUntil,
  final String? message,
  final QuoteApprovalHint? approval,
}) {
  factory QuoteListing.fromJson(Map<String, Object?> json) {
    final intervention = Json.childOrNull(json, 'intervention');
    final approval = Json.childOrNull(json, 'approval');
    return QuoteListing(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      status: QuoteStatus.parse(Json.string(json, 'status')),
      supplierPartyId: Json.string(json, 'supplier_party_id'),
      issuedOn: Json.day(json, 'issued_on'),
      totalGross: Money.fromJson(json, 'total_gross'),
      interventionId: intervention == null
          ? Json.stringOrNull(json, 'intervention_id')
          : Json.string(intervention, 'id'),
      interventionReference: intervention == null
          ? null
          : Json.stringOrNull(intervention, 'reference'),
      validUntil: json['valid_until'] == null
          ? null
          : Json.day(json, 'valid_until'),
      message: Json.stringOrNull(json, 'message'),
      approval: approval == null ? null : QuoteApprovalHint.fromJson(approval),
    );
  }
}

class const QuoteSubmissionLine({
  required final String label,
  required final int quantityMilli,
  required final Money unitPrice,
  required final Money gross,
  final String? unit,
}) {
  factory QuoteSubmissionLine.fromJson(Map<String, Object?> json) =>
      QuoteSubmissionLine(
        label: Json.string(json, 'label'),
        quantityMilli: Json.integer(json, 'quantity_milli'),
        unitPrice: Money.fromJson(json, 'unit_price'),
        gross: Money.fromJson(json, 'gross_amount'),
        unit: Json.stringOrNull(json, 'unit'),
      );
}

class const QuoteCeiling({
  required final bool requiresApproval,
  required final Money committedWithQuote,
  final Money? amount,
  final Money? exceededBy,
}) {
  factory QuoteCeiling.fromJson(Map<String, Object?> json) => QuoteCeiling(
    requiresApproval: Json.boolean(json, 'requires_approval'),
    committedWithQuote: Money.fromJson(json, 'committed_with_quote'),
    amount: Money.fromJsonOrNull(json, 'amount'),
    exceededBy: Money.fromJsonOrNull(json, 'exceeded_by'),
  );
}

class const QuoteSubmission({
  required final String quoteId,
  required final String reference,
  required final QuoteStatus status,
  required final int lockVersion,
  required final Money totalNet,
  required final Money totalTax,
  required final Money totalGross,
  required final List<QuoteSubmissionLine> lines,
  required final QuoteCeiling ceiling,
  required final String interventionId,
  required final String interventionTitle,
  required final int responseDeadlineHours,
  final String? supplierName,
  final String? mandantName,
  final String? mandateReference,
  final String? message,
  final DateTime? validUntil,
  final DateTime? nextPayoutOn,
}) {
  factory QuoteSubmission.fromJson(Map<String, Object?> json) {
    final quote = Json.child(json, 'quote');
    final intervention = Json.child(json, 'intervention');
    final supplier = Json.childOrNull(json, 'supplier');
    final mandant = Json.childOrNull(json, 'mandant');
    final mandate = Json.childOrNull(json, 'mandate');
    return QuoteSubmission(
      quoteId: Json.string(quote, 'id'),
      reference: Json.string(quote, 'reference'),
      status: QuoteStatus.parse(Json.string(quote, 'status')),
      lockVersion: Json.integer(quote, 'lock_version'),
      totalNet: Money.fromJson(quote, 'total_net'),
      totalTax: Money.fromJson(quote, 'total_tax'),
      totalGross: Money.fromJson(quote, 'total_gross'),
      lines: [
        for (final line in Json.list(quote['lines'], 'lines'))
          QuoteSubmissionLine.fromJson(Json.object(line, 'ligne')),
      ],
      ceiling: QuoteCeiling.fromJson(Json.child(json, 'ceiling')),
      interventionId: Json.string(intervention, 'id'),
      interventionTitle: Json.string(intervention, 'title'),
      responseDeadlineHours: Json.integer(json, 'response_deadline_hours'),
      supplierName: supplier == null
          ? null
          : Json.stringOrNull(supplier, 'name'),
      mandantName: mandant == null ? null : Json.stringOrNull(mandant, 'name'),
      mandateReference: mandate == null
          ? null
          : Json.stringOrNull(mandate, 'reference'),
      message: Json.stringOrNull(quote, 'message'),
      validUntil: quote['valid_until'] == null
          ? null
          : Json.day(quote, 'valid_until'),
      nextPayoutOn: json['next_payout_on'] == null
          ? null
          : Json.day(json, 'next_payout_on'),
    );
  }
}

import '../../../../core/utils/json_reader.dart';
import 'mandate.dart';
import 'mandate_terms.dart';

class const MandateTermination({
  required final DateTime noticeGivenOn,
  required final DateTime? effectiveOn,
  required final String reason,
  required final String? note,
}) {
  factory MandateTermination.fromJson(Map<String, Object?> json) =>
      MandateTermination(
        noticeGivenOn: Json.day(json, 'notice_given_on'),
        effectiveOn: json['effective_on'] == null
            ? null
            : Json.day(json, 'effective_on'),
        reason: Json.string(json, 'reason'),
        note: Json.stringOrNull(json, 'note'),
      );
}

class const MandateDetail({
  required final Mandate summary,
  required final int renewalMonths,
  required final int noticeMonths,
  required final DateTime? signedOn,
  required final String? signedFileId,
  required final MandateTermination? termination,
  required final String? note,
  required final List<MandateTerms> termsHistory,
}) {
  factory MandateDetail.fromJson(Map<String, Object?> json) {
    final termination = Json.childOrNull(json, 'termination');
    return MandateDetail(
      summary: Mandate.fromJson(json),
      renewalMonths: Json.integer(json, 'renewal_months'),
      noticeMonths: Json.integer(json, 'notice_months'),
      signedOn: json['signed_on'] == null ? null : Json.day(json, 'signed_on'),
      signedFileId: Json.stringOrNull(json, 'signed_file_id'),
      termination: termination == null
          ? null
          : MandateTermination.fromJson(termination),
      note: Json.stringOrNull(json, 'note'),
      termsHistory: [
        for (final term in Json.list(json['terms_history'], 'conditions'))
          MandateTerms.fromJson(Json.object(term, 'conditions')),
      ],
    );
  }

  String get id => summary.id;
  int get lockVersion => summary.lockVersion;
}

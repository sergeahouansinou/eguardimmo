import '../../../../core/utils/formatters.dart';
import 'mandate_enums.dart';

String _day(DateTime date) => Formatters.isoDate(date);

class const TermsInput({
  required final FeeKind feeKind,
  required final int? feeBasisPoints,
  required final int? feeFlatMinor,
  required final int payoutDay,
  required final int worksLimitMinor,
  required final FeeBase feeBase,
  required final int feeMinimumMinor,
  required final FeeTaxMode taxMode,
  final int? lettingFeeBasisPoints,
  final int? worksFeeBasisPoints,
}) {
  Map<String, Object?> toJson() => {
    'fee_kind': feeKind.key,
    if (feeKind == FeeKind.percentage) 'fee_basis_points': feeBasisPoints,
    if (feeKind == FeeKind.flat) 'fee_flat_amount': feeFlatMinor,
    'payout_day': payoutDay,
    'works_limit_amount': worksLimitMinor,
    'fee_base': feeBase.key,
    'fee_minimum_amount': feeMinimumMinor,
    'fee_tax_mode': taxMode.key,
    'letting_fee_basis_points': ?lettingFeeBasisPoints,
    'works_fee_basis_points': ?worksFeeBasisPoints,
  };
}

class const UnitInput({
  required final String unitId,
  final DateTime? validFrom,
}) {
  Map<String, Object?> toJson() => {
    'unit_id': unitId,
    if (validFrom case final from?) 'valid_from': _day(from),
  };
}

class const NewMandateCommand({
  required final String mandantPartyId,
  required final String mandateTypeId,
  required final DateTime startsOn,
  required final DateTime endDate,
  required final bool tacitRenewal,
  required final int renewalMonths,
  required final int noticeMonths,
  required final String currency,
  required final String? note,
  required final TermsInput terms,
  required final List<UnitInput> units,
}) {
  Map<String, Object?> toJson() => {
    'mandant_party_id': mandantPartyId,
    'mandate_type_term_id': mandateTypeId,
    'starts_on': _day(startsOn),
    'end_date': _day(endDate),
    'tacit_renewal': tacitRenewal,
    'renewal_months': renewalMonths,
    'notice_months': noticeMonths,
    'currency': currency,
    if (note != null && note!.isNotEmpty) 'note': note,
    'terms': terms.toJson(),
    'units': [for (final unit in units) unit.toJson()],
  };
}

/// Modification d'un mandat : un brouillon change tout ; un mandat en cours
/// ne change que le renouvellement tacite, sa durée et la note.
class const MandateChanges({
  required final bool tacitRenewal,
  required final int renewalMonths,
  required final String? note,
  final NewMandateCommand? draft,
}) {
  Map<String, Object?> toJson(int lockVersion) => {
    'lock_version': lockVersion,
    if (draft case final full?) ...{
      'mandant_party_id': full.mandantPartyId,
      'mandate_type_term_id': full.mandateTypeId,
      'starts_on': _day(full.startsOn),
      'end_date': _day(full.endDate),
      'currency': full.currency,
      'notice_months': full.noticeMonths,
      'terms': full.terms.toJson(),
      'units': [for (final unit in full.units) unit.toJson()],
    },
    'tacit_renewal': tacitRenewal,
    'renewal_months': renewalMonths,
    'note': note,
  };
}

class const ActivateCommand({
  required final DateTime signedOn,
  final String? signedFileId,
}) {}

class const TerminateCommand({
  required final DateTime noticeGivenOn,
  required final DateTime effectiveOn,
  required final String reason,
  required final bool amicable,
  final String? note,
}) {
  Map<String, Object?> toJson(int lockVersion) => {
    'lock_version': lockVersion,
    'notice_given_on': _day(noticeGivenOn),
    'effective_on': _day(effectiveOn),
    'reason': reason,
    'amicable': amicable,
    if (note != null && note!.isNotEmpty) 'note': note,
  };
}

class const AmendCommand({
  required final DateTime effectiveOn,
  required final String signedFileId,
  final FeeKind? feeKind,
  final int? feeBasisPoints,
  final int? feeFlatMinor,
  final int? payoutDay,
  final int? worksLimitMinor,
  final FeeBase? feeBase,
  final int? feeMinimumMinor,
  final FeeTaxMode? taxMode,
}) {
  Map<String, Object?> toJson(int lockVersion) => {
    'lock_version': lockVersion,
    'effective_on': _day(effectiveOn),
    'signed_file_id': signedFileId,
    'fee_kind': ?feeKind?.key,
    'fee_basis_points': ?feeBasisPoints,
    'fee_flat_amount': ?feeFlatMinor,
    'payout_day': ?payoutDay,
    'works_limit_amount': ?worksLimitMinor,
    'fee_base': ?feeBase?.key,
    'fee_minimum_amount': ?feeMinimumMinor,
    'fee_tax_mode': ?taxMode?.key,
  };
}

class const ShareCommand({
  required final String storedFileId,
  required final MandateDocumentKind kind,
}) {}

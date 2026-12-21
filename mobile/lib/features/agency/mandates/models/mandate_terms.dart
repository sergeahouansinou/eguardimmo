import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'mandate_enums.dart';
import 'mandate_format.dart';

class const MandateTerms({
  required final String id,
  required final FeeKind feeKind,
  required final int? feeBasisPoints,
  required final Money? feeFlatAmount,
  required final int payoutDay,
  required final Money worksLimit,
  required final FeeBase? feeBase,
  required final Money feeMinimum,
  required final FeeTaxMode taxMode,
  required final int? lettingFeeBasisPoints,
  required final int? worksFeeBasisPoints,
  required final String? signedFileId,
  required final DateTime validFrom,
  required final DateTime? validTo,
  required final TermReason reason,
}) {
  factory MandateTerms.fromJson(Map<String, Object?> json) => MandateTerms(
    id: Json.string(json, 'id'),
    feeKind: FeeKind.parse(Json.string(json, 'fee_kind')),
    feeBasisPoints: Json.integerOrNull(json, 'fee_basis_points'),
    feeFlatAmount: Money.fromJsonOrNull(json, 'fee_flat_amount'),
    payoutDay: Json.integer(json, 'payout_day'),
    worksLimit: Money.fromJson(json, 'works_limit_amount'),
    feeBase: json['fee_base'] == null
        ? null
        : FeeBase.parse(Json.string(json, 'fee_base')),
    feeMinimum: Money.fromJson(json, 'fee_minimum_amount'),
    taxMode: FeeTaxMode.parse(Json.string(json, 'fee_tax_mode')),
    lettingFeeBasisPoints: Json.integerOrNull(json, 'letting_fee_basis_points'),
    worksFeeBasisPoints: Json.integerOrNull(json, 'works_fee_basis_points'),
    signedFileId: Json.stringOrNull(json, 'signed_file_id'),
    validFrom: Json.day(json, 'valid_from'),
    validTo: json['valid_to'] == null ? null : Json.day(json, 'valid_to'),
    reason: TermReason.parse(Json.string(json, 'reason')),
  );

  String get feeText => switch (feeKind) {
    FeeKind.percentage =>
      '${BasisPoints.text(feeBasisPoints ?? 0)} du ${(feeBase ?? FeeBase.rent) == FeeBase.rent ? 'loyer' : 'loyer et des charges'}',
    FeeKind.flat => '${feeFlatAmount?.text ?? '—'} par mois',
  };
}

/// Honoraires tels que les résume le module Reporting (`fee`).
abstract final class MandateFeeText() {
  static String of(Map<String, Object?> fee) {
    final kind = FeeKind.parse(Json.string(fee, 'kind'));
    final base = fee['base'] == null
        ? FeeBase.rent
        : FeeBase.parse(Json.string(fee, 'base'));
    return switch (kind) {
      FeeKind.percentage =>
        '${BasisPoints.text(Json.integer(fee, 'basis_points'))} du ${base == FeeBase.rent ? 'loyer' : 'loyer et des charges'}',
      FeeKind.flat => '${Money.fromJson(fee, 'flat_amount').text} par mois',
    };
  }
}

import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'mandate_enums.dart';

class const MandateTermDefaults({
  required final FeeKind feeKind,
  required final int? feeBasisPoints,
  required final Money? feeFlatAmount,
  required final FeeBase feeBase,
  required final Money feeMinimum,
  required final FeeTaxMode taxMode,
  required final int payoutDay,
  required final Money worksLimit,
  required final int? lettingFeeBasisPoints,
  required final int? worksFeeBasisPoints,
  required final String currency,
  required final int lockVersion,
}) {
  factory MandateTermDefaults.fromJson(Map<String, Object?> json) =>
      MandateTermDefaults(
        feeKind: FeeKind.parse(Json.string(json, 'fee_kind')),
        feeBasisPoints: Json.integerOrNull(json, 'fee_basis_points'),
        feeFlatAmount: Money.fromJsonOrNull(json, 'fee_flat_amount'),
        feeBase: FeeBase.parse(Json.string(json, 'fee_base')),
        feeMinimum: Money.fromJson(json, 'fee_minimum_amount'),
        taxMode: FeeTaxMode.parse(Json.string(json, 'fee_tax_mode')),
        payoutDay: Json.integer(json, 'payout_day'),
        worksLimit: Money.fromJson(json, 'works_limit_amount'),
        lettingFeeBasisPoints: Json.integerOrNull(
          json,
          'letting_fee_basis_points',
        ),
        worksFeeBasisPoints: Json.integerOrNull(json, 'works_fee_basis_points'),
        currency: Json.string(json, 'currency'),
        lockVersion: Json.integer(json, 'lock_version'),
      );
}

/// Honoraires par défaut (null tant que l'agence n'en a pas défini) et devise
/// de l'organisation, dans laquelle se saisissent les montants.
class const TermDefaultsState({
  required final MandateTermDefaults? defaults,
  required final String currency,
}) {}

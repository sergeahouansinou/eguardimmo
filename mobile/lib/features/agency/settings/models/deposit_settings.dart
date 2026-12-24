import '../../../../core/utils/json_reader.dart';

class const DepositSettings({
  required final int capMonths,
  required final int returnDaysCompliant,
  required final int returnDaysDamaged,
  required final int latePenaltyBasisPoints,
}) {
  factory DepositSettings.fromJson(Map<String, Object?> json) =>
      DepositSettings(
        capMonths: Json.integer(json, 'cap_months'),
        returnDaysCompliant: Json.integer(json, 'return_days_compliant'),
        returnDaysDamaged: Json.integer(json, 'return_days_damaged'),
        latePenaltyBasisPoints: Json.integer(json, 'late_penalty_basis_points'),
      );

  Map<String, Object?> toJson() => {
    'cap_months': capMonths,
    'return_days_compliant': returnDaysCompliant,
    'return_days_damaged': returnDaysDamaged,
    'late_penalty_basis_points': latePenaltyBasisPoints,
  };
}

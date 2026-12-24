import '../../../../core/utils/json_reader.dart';

class const BillingSettings({
  required final int paymentDays,
  required final int graceDays,
  required final int lateRateBasisPoints,
  required final bool autoSendReceipts,
}) {
  static const lateRates = [0, 300, 500, 800, 1000, 1200, 1500, 2000];
  static const paymentDaysRange = (min: 1, max: 90);
  static const graceDaysRange = (min: 0, max: 30);

  factory BillingSettings.fromJson(Map<String, Object?> json) =>
      BillingSettings(
        paymentDays: Json.integer(json, 'payment_days'),
        graceDays: Json.integer(json, 'grace_days'),
        lateRateBasisPoints: Json.integer(json, 'late_rate_basis_points'),
        autoSendReceipts: Json.boolean(json, 'auto_send_receipts'),
      );

  Map<String, Object?> toJson() => {
    'payment_days': paymentDays,
    'grace_days': graceDays,
    'late_rate_basis_points': lateRateBasisPoints,
    'auto_send_receipts': autoSendReceipts,
  };
}

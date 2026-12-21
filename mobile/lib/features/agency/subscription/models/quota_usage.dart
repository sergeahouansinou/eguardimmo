import '../../../../core/utils/json_reader.dart';

class const QuotaUsage({
  required final String feature,
  required final int used,
  required final int? limit,
  required final String unit,
}) {
  factory QuotaUsage.fromJson(Map<String, Object?> json) => QuotaUsage(
    feature: Json.string(json, 'feature'),
    used: Json.integer(json, 'used'),
    limit: Json.integerOrNull(json, 'limit'),
    unit: Json.string(json, 'unit'),
  );

  bool get unlimited => limit == null;

  bool get disabled => limit == 0;

  double get ratio {
    final max = limit;
    if (max == null || max <= 0) return 0;
    return used / max;
  }
}

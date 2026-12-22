import '../../../../core/utils/json_reader.dart';

class const IrlSettings({
  required final bool enabled,
  required final int referenceQuarter,
  required final int? referenceYear,
  required final int? indexHundredths,
  required final bool notifyRevisions,
}) {
  factory IrlSettings.fromJson(Map<String, Object?> json) => IrlSettings(
    enabled: Json.boolean(json, 'enabled'),
    referenceQuarter: Json.integer(json, 'reference_quarter'),
    referenceYear: Json.integerOrNull(json, 'reference_year'),
    indexHundredths: Json.integerOrNull(json, 'index_hundredths'),
    notifyRevisions: Json.boolean(json, 'notify_revisions'),
  );

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'reference_quarter': referenceQuarter,
    'reference_year': referenceYear,
    'index_hundredths': indexHundredths,
    'notify_revisions': notifyRevisions,
  };
}

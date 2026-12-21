import '../../../../../core/utils/json_reader.dart';

class const BatchFailure({
  required final String installmentId,
  required final String error,
}) {}

class const BatchReport({
  required final int issued,
  required final List<BatchFailure> failures,
  required final bool remaining,
}) {
  factory BatchReport.fromJson(Map<String, Object?> json) => BatchReport(
    issued: Json.integer(json, 'issued'),
    failures: [
      for (final entry in Json.list(json['failed'], 'échecs'))
        BatchFailure(
          installmentId: Json.string(
            Json.object(entry, 'échec'),
            'installment_id',
          ),
          error: Json.string(Json.object(entry, 'échec'), 'error'),
        ),
    ],
    remaining: Json.boolean(json, 'remaining'),
  );

  String get summary {
    final done = issued == 0
        ? 'Aucune émission'
        : '$issued émission${issued > 1 ? 's' : ''}';
    final failed = failures.isEmpty
        ? ''
        : ' · ${failures.length} échec${failures.length > 1 ? 's' : ''}';
    final more = remaining ? ' · il en reste : relancez pour continuer' : '';
    return '$done$failed$more.';
  }
}

class const GenerationReport({
  required final int created,
  required final int existing,
}) {
  factory GenerationReport.fromJson(Map<String, Object?> json) =>
      GenerationReport(
        created: Json.integer(json, 'created'),
        existing: Json.integer(json, 'existing'),
      );

  String get summary => created == 0
      ? 'Aucune échéance à générer : $existing déjà présente${existing > 1 ? 's' : ''}.'
      : '$created échéance${created > 1 ? 's' : ''} générée${created > 1 ? 's' : ''}.';
}

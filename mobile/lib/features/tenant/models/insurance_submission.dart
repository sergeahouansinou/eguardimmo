import '../../../core/utils/json_reader.dart';

class const InsuranceSubmission({
  required final String id,
  required final String status,
  required final String insurer,
  required final DateTime startsOn,
  required final DateTime endsOn,
}) {
  factory InsuranceSubmission.fromJson(Map<String, Object?> json) =>
      InsuranceSubmission(
        id: Json.string(json, 'id'),
        status: Json.string(json, 'status'),
        insurer: Json.string(json, 'insurer'),
        startsOn: Json.day(json, 'starts_on'),
        endsOn: Json.day(json, 'ends_on'),
      );

  String get statusLabel => switch (status) {
    'accepted' => 'Acceptée',
    'rejected' => 'Refusée',
    'withdrawn' => 'Retirée',
    _ => 'En vérification',
  };

  bool get downloadable => status != 'withdrawn';
}

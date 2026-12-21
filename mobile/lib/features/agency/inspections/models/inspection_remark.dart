import '../../../../core/utils/json_reader.dart';

enum RemarkKind(final String key, final String label) {
  complement('complement', 'Complément à l’entrée'),
  heating('heating', 'Chauffage'),
  comment('comment', 'Commentaire sur la sortie');

  static RemarkKind parse(String value) => switch (value) {
    'complement' => complement,
    'heating' => heating,
    'comment' => comment,
    _ => throw FormatException('Type de remarque inconnu : $value'),
  };
}

enum RemarkAnswer(final String key, final String label, final String verb) {
  accepted('accepted', 'Acceptée', 'Accepter'),
  refused('refused', 'Refusée', 'Refuser'),
  noted('noted', 'Prise en note', 'Prendre en note');

  static RemarkAnswer parse(String value) => switch (value) {
    'accepted' => accepted,
    'refused' => refused,
    'noted' => noted,
    _ => throw FormatException('Réponse de remarque inconnue : $value'),
  };
}

class const RemarkPhoto({
  required final String id,
  required final int position,
}) {
  factory RemarkPhoto.fromJson(Map<String, Object?> json) => RemarkPhoto(
    id: Json.string(json, 'id'),
    position: Json.integer(json, 'position'),
  );
}

/// Remarque d'un locataire sur l'état des lieux : une trace, jamais une
/// modification du PDF. L'équipe n'y répond qu'une fois.
class const InspectionRemark({
  required final String id,
  required final String inspectionId,
  required final RemarkKind kind,
  required final String body,
  required final RemarkAnswer? answer,
  required final String? answerBody,
  required final DateTime? answeredAt,
  required final List<RemarkPhoto> photos,
  required final DateTime createdAt,
}) {
  factory InspectionRemark.fromJson(Map<String, Object?> json) {
    final status = Json.string(json, 'status');
    if (status != 'open' && status != 'answered') {
      throw FormatException('Statut de remarque inconnu : $status');
    }
    final answer = Json.stringOrNull(json, 'answer');
    return InspectionRemark(
      id: Json.string(json, 'id'),
      inspectionId: Json.string(json, 'inspection_id'),
      kind: RemarkKind.parse(Json.string(json, 'kind')),
      body: Json.string(json, 'body'),
      answer: answer == null ? null : RemarkAnswer.parse(answer),
      answerBody: Json.stringOrNull(json, 'answer_body'),
      answeredAt: Json.dateOrNull(json, 'answered_at'),
      photos: [
        for (final photo in Json.list(json['photos'], 'photos'))
          RemarkPhoto.fromJson(Json.object(photo, 'photo')),
      ]..sort((a, b) => a.position.compareTo(b.position)),
      createdAt: Json.date(json, 'created_at'),
    );
  }

  bool get isOpen => answer == null;
}

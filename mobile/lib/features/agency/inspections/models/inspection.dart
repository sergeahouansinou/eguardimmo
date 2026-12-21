import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';

enum InspectionKind(final String key, final String label) {
  entry('entry', 'Entrée'),
  exit('exit', 'Sortie');

  static InspectionKind parse(String value) => switch (value) {
    'entry' => entry,
    'exit' => exit,
    _ => throw FormatException('Type d’état des lieux inconnu : $value'),
  };
}

enum InspectionPerformer(final String key, final String label) {
  parties('parties', 'Les parties'),
  agent('agent', 'Un mandataire'),
  bailiff('bailiff', 'Un commissaire de justice');

  static InspectionPerformer parse(String value) => switch (value) {
    'parties' => parties,
    'agent' => agent,
    'bailiff' => bailiff,
    _ => throw FormatException('Auteur d’état des lieux inconnu : $value'),
  };
}

class const Signatory({
  required final String name,
  required final String capacity,
  required final DateTime date,
}) {
  factory Signatory.fromJson(Map<String, Object?> json) => Signatory(
    name: Json.string(json, 'name'),
    capacity: Json.string(json, 'capacity'),
    date: Json.day(json, 'date'),
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'capacity': capacity,
    'date': Formatters.isoDate(date),
  };

  @override
  bool operator ==(Object other) =>
      other is Signatory &&
      other.name == name &&
      other.capacity == capacity &&
      other.date == date;

  @override
  int get hashCode => Object.hash(name, capacity, date);
}

/// État des lieux tel que le serveur le stocke : un PDF et des métadonnées
/// (type, date, auteur, signataires déclarés, conformité de la sortie).
/// Aucune pièce, aucun élément, aucune photo ni image de signature n'est
/// conservé côté serveur.
class const Inspection({
  required final String id,
  required final String leaseId,
  required final InspectionKind kind,
  required final DateTime performedOn,
  required final InspectionPerformer performer,
  required final List<Signatory> signatories,
  required final bool? exitMatchesEntry,
  required final String storedFileId,
  required final DateTime? publishedAt,
  required final int lockVersion,
  required final DateTime createdAt,
}) {
  factory Inspection.fromJson(Map<String, Object?> json) {
    final conformity = json['exit_matches_entry'];
    if (conformity != null && conformity is! bool) {
      throw const FormatException('« exit_matches_entry » : booléen attendu');
    }
    return Inspection(
      id: Json.string(json, 'id'),
      leaseId: Json.string(json, 'lease_id'),
      kind: InspectionKind.parse(Json.string(json, 'kind')),
      performedOn: Json.day(json, 'performed_on'),
      performer: InspectionPerformer.parse(Json.string(json, 'performed_by')),
      signatories: [
        for (final entry in Json.list(json['signatories'], 'signatories'))
          Signatory.fromJson(Json.object(entry, 'signataire')),
      ],
      exitMatchesEntry: conformity as bool?,
      storedFileId: Json.string(json, 'stored_file_id'),
      publishedAt: Json.dateOrNull(json, 'published_at'),
      lockVersion: Json.integer(json, 'lock_version'),
      createdAt: Json.date(json, 'created_at'),
    );
  }

  bool get isPublished => publishedAt != null;

  bool get isDraft => publishedAt == null;
}

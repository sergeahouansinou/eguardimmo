import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import 'inspection_element.dart';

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
  agent('agent', 'L’agence'),
  bailiff('bailiff', 'Commissaire de justice');

  static InspectionPerformer parse(String value) => switch (value) {
    'parties' => parties,
    'agent' => agent,
    'bailiff' => bailiff,
    _ => throw FormatException('Auteur d’état des lieux inconnu : $value'),
  };
}

/// Statut dérivé par le serveur : brouillon sans PDF, PDF clôturé, publié.
enum InspectionStatus(final String key, final String label) {
  inProgress('in_progress', 'En cours'),
  recorded('recorded', 'Enregistré'),
  published('published', 'Publié');

  static InspectionStatus parse(String value) => switch (value) {
    'in_progress' => inProgress,
    'recorded' => recorded,
    'published' => published,
    _ => throw FormatException('Statut d’état des lieux inconnu : $value'),
  };
}

enum SignatoryOutcome(final String key) {
  signed('signed'),
  refused('refused');

  static SignatoryOutcome parse(String value) => switch (value) {
    'signed' => signed,
    'refused' => refused,
    _ => throw FormatException('Issue de signature inconnue : $value'),
  };
}

class const Signatory({
  required final String name,
  required final String capacity,
  required final DateTime date,
  required final SignatoryOutcome outcome,
  final String? refusalReason,
}) {
  factory Signatory.fromJson(Map<String, Object?> json) => Signatory(
    name: Json.string(json, 'name'),
    capacity: Json.string(json, 'capacity'),
    date: Json.day(json, 'date'),
    outcome: SignatoryOutcome.parse(Json.string(json, 'outcome')),
    refusalReason: Json.stringOrNull(json, 'refusal_reason'),
  );

  bool get refused => outcome == SignatoryOutcome.refused;

  Map<String, Object?> toJson() => {
    'name': name,
    'capacity': capacity,
    'date': Formatters.isoDate(date),
    'outcome': outcome.key,
    'refusal_reason': ?refusalReason,
  };

  @override
  bool operator ==(Object other) =>
      other is Signatory &&
      other.name == name &&
      other.capacity == capacity &&
      other.date == date &&
      other.outcome == outcome &&
      other.refusalReason == refusalReason;

  @override
  int get hashCode => Object.hash(name, capacity, date, outcome, refusalReason);
}

/// Client présent à l'état des lieux, saisi à la clôture.
class const InspectionClient({
  required final String firstName,
  required final String lastName,
  required final String email,
}) {
  factory InspectionClient.fromJson(Map<String, Object?> json) =>
      InspectionClient(
        firstName: Json.string(json, 'first_name'),
        lastName: Json.string(json, 'last_name'),
        email: Json.string(json, 'email'),
      );

  String get fullName => '$firstName $lastName';
}

/// Ressource `InspectionResource` : l'état, ses signataires et, sur la fiche,
/// ses éléments saisis dans l'ordre.
class const Inspection({
  required final String id,
  required final String reference,
  required final String leaseId,
  required final InspectionKind kind,
  required final InspectionStatus status,
  required final DateTime performedOn,
  required final InspectionPerformer performer,
  required final String? notes,
  required final List<Signatory> signatories,
  required final bool? exitMatchesEntry,
  required final String? storedFileId,
  required final InspectionClient? client,
  required final bool hasIdentityDocument,
  required final DateTime? publishedAt,
  required final int lockVersion,
  required final DateTime createdAt,
  required final DateTime? closedAt,
  required final int elementsCount,
  required final List<InspectionElement> elements,
}) {
  factory Inspection.fromJson(Map<String, Object?> json) {
    final conformity = json['exit_matches_entry'];
    if (conformity != null && conformity is! bool) {
      throw const FormatException('« exit_matches_entry » : booléen attendu');
    }
    final client = Json.childOrNull(json, 'client');
    final elements = json['elements'];
    return Inspection(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      leaseId: Json.string(json, 'lease_id'),
      kind: InspectionKind.parse(Json.string(json, 'kind')),
      status: InspectionStatus.parse(Json.string(json, 'status')),
      performedOn: Json.day(json, 'performed_on'),
      performer: InspectionPerformer.parse(Json.string(json, 'performed_by')),
      notes: Json.stringOrNull(json, 'notes'),
      signatories: [
        for (final entry in Json.list(json['signatories'], 'signatories'))
          Signatory.fromJson(Json.object(entry, 'signataire')),
      ],
      exitMatchesEntry: conformity as bool?,
      storedFileId: Json.stringOrNull(json, 'stored_file_id'),
      client: client == null ? null : InspectionClient.fromJson(client),
      hasIdentityDocument: Json.boolean(json, 'has_identity_document'),
      publishedAt: Json.dateOrNull(json, 'published_at'),
      lockVersion: Json.integer(json, 'lock_version'),
      createdAt: Json.date(json, 'created_at'),
      closedAt: Json.dateOrNull(json, 'closed_at'),
      elementsCount: Json.integer(json, 'elements_count'),
      elements: elements == null
          ? const []
          : [
              for (final entry in Json.list(elements, 'éléments'))
                InspectionElement.fromJson(Json.object(entry, 'élément')),
            ],
    );
  }

  String get countLabel => elementsCountLabel(elementsCount);

  bool get isInProgress => status == InspectionStatus.inProgress;

  bool get isPublished => status == InspectionStatus.published;

  bool get hasDocument => storedFileId != null;

  List<String> get zones => [
    for (final zone in {for (final e in elements) e.zone}) zone,
  ];
}

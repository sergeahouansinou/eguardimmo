import '../../../../core/utils/json_reader.dart';
import '../../../../core/widgets/status_pill.dart';

enum ActivityGroup(final String? wire, final String label) {
  all(null, 'Tout'),
  money('money', 'Argent'),
  rights('rights', 'Droits'),
  documents('documents', 'Documents'),
}

enum ActivityPeriod(final int? days, final String label) {
  all(null, 'Toute la période'),
  week(7, '7 jours'),
  month(30, '30 jours'),
  quarter(90, '90 jours'),
}

class const ActivityActor({
  required final String kind,
  required final String? name,
}) {
  factory ActivityActor.fromJson(Map<String, Object?> json) => ActivityActor(
    kind: Json.string(json, 'kind'),
    name: Json.stringOrNull(json, 'name'),
  );

  String get display =>
      name ??
      switch (kind) {
        'member' => 'Membre de l’équipe',
        'tenant' => 'Locataire',
        'owner' => 'Propriétaire',
        'support' => 'Support eGuardImmo',
        'system' => 'Système',
        _ => 'Autre',
      };
}

class const ActivitySubject({
  required final String type,
  required final String? label,
}) {
  factory ActivitySubject.fromJson(Map<String, Object?> json) =>
      ActivitySubject(
        type: Json.string(json, 'type'),
        label: Json.stringOrNull(json, 'label'),
      );
}

class const ActivityEntry({
  required final String id,
  required final DateTime occurredAt,
  required final String type,
  required final String label,
  required final ActivityActor actor,
  required final ActivitySubject? subject,
  required final String? ip,
  required final String? device,
}) {
  factory ActivityEntry.fromJson(Map<String, Object?> json) {
    final subject = Json.childOrNull(json, 'subject');
    return ActivityEntry(
      id: Json.string(json, 'id'),
      occurredAt: Json.date(json, 'occurred_at'),
      type: Json.string(json, 'type'),
      label: Json.string(json, 'label'),
      actor: ActivityActor.fromJson(Json.child(json, 'actor')),
      subject: subject == null ? null : ActivitySubject.fromJson(subject),
      ip: Json.stringOrNull(json, 'ip'),
      device: Json.stringOrNull(json, 'device'),
    );
  }

  String get typeLabel => switch (type) {
    'droits' => 'Droits',
    'paiement' => 'Paiement',
    'document' => 'Document',
    'export' => 'Export',
    'securite' => 'Sécurité',
    'autre' => 'Autre',
    _ => type,
  };

  PillTone get typeTone => switch (type) {
    'paiement' => PillTone.info,
    'securite' => PillTone.warning,
    'droits' => PillTone.success,
    _ => PillTone.neutral,
  };
}

class const ActivityDetail({
  required final ActivityEntry entry,
  required final String? reference,
  required final Map<String, Object?> changes,
  required final Map<String, Object?> metadata,
}) {
  factory ActivityDetail.fromJson(Map<String, Object?> json) => ActivityDetail(
    entry: ActivityEntry.fromJson(json),
    reference: Json.stringOrNull(json, 'reference'),
    changes: Json.child(json, 'changes'),
    metadata: Json.child(json, 'metadata'),
  );
}

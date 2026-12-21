import '../../../../core/utils/json_reader.dart';

enum CampaignStatus(final String wire, final String label) {
  draft('draft', 'Brouillon'),
  scheduled('scheduled', 'Programmée'),
  sending('sending', 'Envoi en cours'),
  sent('sent', 'Envoyée'),
  cancelled('cancelled', 'Annulée');

  static CampaignStatus parse(String wire) {
    for (final status in values) {
      if (status.wire == wire) return status;
    }
    throw FormatException('Statut de diffusion inconnu : $wire');
  }

  bool get editable => this == draft;
  bool get sendable => this == draft || this == scheduled;
  bool get cancellable => this == scheduled;
  bool get hasResults => this == sending || this == sent;
}

enum CampaignAudience(
  final String wire,
  final String label,
  final List<String> mergeFields,
) {
  tenants('tenants', 'Locataires', ['Prénom', 'Bien', 'Mois', 'Échéance']),
  mandants('mandants', 'Mandants', ['Prénom', 'Mandat', 'Mois']);

  static CampaignAudience parse(String wire) {
    for (final audience in values) {
      if (audience.wire == wire) return audience;
    }
    throw FormatException('Audience de diffusion inconnue : $wire');
  }
}

class const CampaignAttachment({
  required final String id,
  required final String name,
  required final int sizeBytes,
}) {
  factory CampaignAttachment.fromJson(Map<String, Object?> json) =>
      CampaignAttachment(
        id: Json.string(json, 'id'),
        name: Json.string(json, 'name'),
        sizeBytes: Json.integer(json, 'size_bytes'),
      );
}

class const CampaignMetrics({
  required final int sent,
  required final int read,
  required final int bounced,
  required final int failed,
  required final int suppressed,
  required final int skippedNoEmail,
  required final int unsubscribed,
}) {
  factory CampaignMetrics.fromJson(Map<String, Object?> json) =>
      CampaignMetrics(
        sent: Json.integer(json, 'sent'),
        read: Json.integer(json, 'read'),
        bounced: Json.integer(json, 'bounced'),
        failed: Json.integer(json, 'failed'),
        suppressed: Json.integer(json, 'suppressed'),
        skippedNoEmail: Json.integer(json, 'skipped_no_email'),
        unsubscribed: Json.integer(json, 'unsubscribed'),
      );
}

class const Campaign({
  required final String id,
  required final String subject,
  required final String? body,
  required final CampaignAudience audience,
  required final String audienceLabel,
  required final List<String> buildingIds,
  required final List<String> buildingNames,
  required final int? estimatedRecipientCount,
  required final CampaignStatus status,
  required final bool copyToHistory,
  required final DateTime? scheduledAt,
  required final DateTime? sentAt,
  required final DateTime? cancelledAt,
  required final bool contentPurged,
  required final int recipientCount,
  required final int failedCount,
  required final CampaignMetrics metrics,
  required final List<CampaignAttachment> attachments,
  required final int lockVersion,
  required final DateTime createdAt,
}) {
  factory Campaign.fromJson(Map<String, Object?> json) => Campaign(
    id: Json.string(json, 'id'),
    subject: Json.string(json, 'subject'),
    body: Json.stringOrNull(json, 'body'),
    audience: CampaignAudience.parse(Json.string(json, 'audience')),
    audienceLabel: Json.string(json, 'audience_label'),
    buildingIds: Json.strings(json, 'building_ids'),
    buildingNames: Json.strings(json, 'building_names'),
    estimatedRecipientCount: Json.integerOrNull(
      json,
      'estimated_recipient_count',
    ),
    status: CampaignStatus.parse(Json.string(json, 'status')),
    copyToHistory: Json.boolean(json, 'copy_to_history'),
    scheduledAt: Json.dateOrNull(json, 'scheduled_at'),
    sentAt: Json.dateOrNull(json, 'sent_at'),
    cancelledAt: Json.dateOrNull(json, 'cancelled_at'),
    contentPurged: Json.boolean(json, 'content_purged'),
    recipientCount: Json.integer(json, 'recipient_count'),
    failedCount: Json.integer(json, 'failed_count'),
    metrics: CampaignMetrics.fromJson(Json.child(json, 'metrics')),
    attachments: [
      for (final entry in Json.list(json['attachments'], 'attachments'))
        CampaignAttachment.fromJson(Json.object(entry, 'pièce jointe')),
    ],
    lockVersion: Json.integer(json, 'lock_version'),
    createdAt: Json.date(json, 'created_at'),
  );

  DateTime get referenceDate => switch (status) {
    CampaignStatus.scheduled => scheduledAt ?? createdAt,
    CampaignStatus.sent || CampaignStatus.sending => sentAt ?? createdAt,
    CampaignStatus.cancelled => cancelledAt ?? createdAt,
    CampaignStatus.draft => createdAt,
  };
}

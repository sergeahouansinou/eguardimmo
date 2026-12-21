import '../../../../../core/utils/json_reader.dart';

enum LeadStatus(final String key, final String label) {
  fresh('new', 'Nouvelle'),
  answered('answered', 'Répondue');

  static LeadStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut de demande inconnu : $value');
  }
}

class const Lead({
  required final String id,
  required final LeadStatus status,
  required final String listingId,
  required final String listingRef,
  required final String requestedSlot,
  required final DateTime createdAt,
  required final String requesterName,
  final String? listingTitle,
  final String? message,
  final DateTime? answeredAt,
  final String? eventId,
}) {
  factory Lead.fromJson(Map<String, Object?> json) {
    final listing = Json.child(json, 'listing');
    return Lead(
      id: Json.string(json, 'id'),
      status: LeadStatus.parse(Json.string(json, 'status')),
      listingId: Json.string(listing, 'id'),
      listingRef: Json.string(listing, 'public_ref'),
      listingTitle: Json.stringOrNull(listing, 'title'),
      requestedSlot: Json.string(json, 'requested_slot'),
      message: Json.stringOrNull(json, 'message'),
      createdAt: Json.date(json, 'created_at'),
      answeredAt: Json.dateOrNull(json, 'answered_at'),
      eventId: Json.stringOrNull(json, 'event_id'),
      requesterName: Json.string(Json.child(json, 'requester'), 'display_name'),
    );
  }

  bool get isNew => status == LeadStatus.fresh;

  String get listingName => listingTitle ?? 'Annonce $listingRef';

  String? get excerpt {
    final text = message?.trim();
    if (text == null || text.isEmpty) return null;
    final line = text.replaceAll(RegExp(r'\s+'), ' ');
    return line.length <= 90 ? line : '${line.substring(0, 89)}…';
  }
}

enum LeadFilter(final String label, final LeadStatus? status) {
  all('Toutes', null),
  fresh('Nouvelles', LeadStatus.fresh),
  answered('Répondues', LeadStatus.answered),
}

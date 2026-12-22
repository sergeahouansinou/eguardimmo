import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'lead_enums.dart';

class const LeadListing({
  required final String id,
  required final String publicRef,
  required final LeadListingState state,
  required final String priceUnit,
  final String? title,
  final String? city,
  final Money? price,
}) {
  factory LeadListing.fromJson(Map<String, Object?> json) => LeadListing(
    id: Json.string(json, 'id'),
    publicRef: Json.string(json, 'public_ref'),
    title: Json.stringOrNull(json, 'title'),
    state: LeadListingState.parse(Json.string(json, 'status')),
    city: Json.stringOrNull(json, 'city'),
    price: Money.fromJsonOrNull(json, 'price'),
    priceUnit: Json.string(json, 'price_unit'),
  );

  String get name => title ?? 'Annonce $publicRef';

  String get nameAndCity => city == null ? name : '$name · $city';

  String? get priceLine {
    final amount = price;
    if (amount == null) return null;
    return '${amount.text} /${priceUnit == 'night' ? 'nuit' : 'mois'}';
  }
}

class const AgencyLead({
  required final String id,
  required final LeadStatus status,
  required final LeadSource source,
  required final LeadListing listing,
  required final String requestedSlot,
  required final DateTime createdAt,
  required final String requesterName,
  final String? message,
  final DateTime? answeredAt,
  final String? eventId,
  final String? email,
  final String? phone,
}) {
  factory AgencyLead.fromJson(Map<String, Object?> json) {
    final requester = Json.child(json, 'requester');
    return AgencyLead(
      id: Json.string(json, 'id'),
      status: LeadStatus.parse(Json.string(json, 'status')),
      source: LeadSource.parse(Json.string(json, 'source')),
      listing: LeadListing.fromJson(Json.child(json, 'listing')),
      requestedSlot: Json.string(json, 'requested_slot'),
      message: Json.stringOrNull(json, 'message'),
      createdAt: Json.date(json, 'created_at'),
      answeredAt: Json.dateOrNull(json, 'answered_at'),
      eventId: Json.stringOrNull(json, 'event_id'),
      requesterName: Json.string(requester, 'display_name'),
      email: Json.stringOrNull(requester, 'email'),
      phone: Json.stringOrNull(requester, 'phone'),
    );
  }

  bool get isNew => status == LeadStatus.fresh;

  String get initials => requesterName
      .split(RegExp(r'[\s-]+'))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => String.fromCharCode(word.runes.first).toUpperCase())
      .join();

  String? get cleanMessage {
    final text = message?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}

import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';
import '../../sebook/models/listing_enums.dart';

enum VisitStatus(final String label) {
  requested('En attente'),
  answered('Répondue');

  static VisitStatus parse(String value) => switch (value) {
    'new' => requested,
    'answered' => answered,
    _ => throw FormatException('Statut de visite inconnu : $value'),
  };
}

/// Résumé de l'annonce d'une demande : `available` est faux quand la fiche
/// publique n'existe plus (annonce retirée).
class const VisitListing({
  required final String ref,
  required final String title,
  required final String? city,
  required final String? hostName,
  required final Money price,
  required final PriceUnit priceUnit,
  required final String? coverUrl,
  required final bool available,
}) {
  factory VisitListing.fromJson(Map<String, Object?> json) => VisitListing(
    ref: Json.string(json, 'ref'),
    title: Json.string(json, 'title'),
    city: Json.stringOrNull(Json.childOrNull(json, 'city') ?? const {}, 'name'),
    hostName: Json.stringOrNull(Json.child(json, 'host'), 'name'),
    price: Money.fromJson(json, 'price'),
    priceUnit: PriceUnit.parse(Json.string(json, 'price_unit')),
    coverUrl: Json.stringOrNull(json, 'cover_url'),
    available: Json.boolean(json, 'available'),
  );
}

/// `VisitHistoryResource` : la demande du voyageur et le résumé de l'annonce
/// (absent si l'annonce a disparu).
class const VisitRequest({
  required final String id,
  required final VisitStatus status,
  required final String slot,
  required final String? message,
  required final DateTime sentAt,
  required final VisitListing? listing,
}) {
  factory VisitRequest.fromJson(Map<String, Object?> json) {
    final listing = Json.childOrNull(json, 'listing');
    return VisitRequest(
      id: Json.string(json, 'id'),
      status: VisitStatus.parse(Json.string(json, 'status')),
      slot: Json.string(json, 'requested_slot'),
      message: Json.stringOrNull(json, 'message'),
      sentAt: Json.date(json, 'created_at'),
      listing: listing == null ? null : VisitListing.fromJson(listing),
    );
  }
}

import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'listing_enums.dart';

class const ListingCity({
  required final String slug,
  required final String name,
  final String? postalCode,
}) {
  factory ListingCity.fromJson(Map<String, Object?> json) => ListingCity(
    slug: Json.string(json, 'slug'),
    name: Json.string(json, 'name'),
    postalCode: Json.stringOrNull(json, 'postal_code'),
  );

  String get label => postalCode == null ? name : '$name ($postalCode)';
}

class const ListingPhoto({
  required final String id,
  required final String url,
  required final int position,
}) {
  factory ListingPhoto.fromJson(Map<String, Object?> json) => ListingPhoto(
    id: Json.string(json, 'id'),
    url: Json.string(json, 'url'),
    position: Json.integer(json, 'position'),
  );
}

class const Listing({
  required final String id,
  required final String publicRef,
  required final ListingKind kind,
  required final ListingCategory category,
  required final ListingStatus status,
  required final List<Amenity> amenities,
  required final int minNights,
  required final CancellationPolicy cancellationPolicy,
  required final List<String> missingForPublication,
  required final int lockVersion,
  final String? title,
  final String? description,
  final ListingCity? city,
  final String? cityId,
  final String? neighbourhood,
  final Money? price,
  final Money? deposit,
  final int? capacity,
  final int? areaM2,
  final int? rooms,
  final DateTime? publishedAt,
  final String? unitId,
  final List<ListingPhoto> photos = const [],
}) {
  factory Listing.fromJson(Map<String, Object?> json) {
    final city = Json.childOrNull(json, 'city');
    final kind = ListingKind.parse(Json.string(json, 'kind'));
    final unit = Json.string(json, 'price_unit');
    if (unit != (kind == ListingKind.shortStay ? 'night' : 'month')) {
      throw FormatException('« price_unit » incohérent avec le type : $unit');
    }
    return Listing(
      id: Json.string(json, 'id'),
      publicRef: Json.string(json, 'public_ref'),
      kind: kind,
      category: ListingCategory.parse(Json.string(json, 'category')),
      status: ListingStatus.parse(Json.string(json, 'status')),
      title: Json.stringOrNull(json, 'title'),
      description: Json.stringOrNull(json, 'description'),
      city: city == null ? null : ListingCity.fromJson(city),
      cityId: Json.stringOrNull(json, 'city_id'),
      neighbourhood: Json.stringOrNull(json, 'neighbourhood'),
      price: Money.fromJsonOrNull(json, 'price'),
      deposit: Money.fromJsonOrNull(json, 'deposit'),
      capacity: Json.integerOrNull(json, 'capacity'),
      areaM2: Json.integerOrNull(json, 'area_m2'),
      rooms: Json.integerOrNull(json, 'rooms'),
      amenities: [
        for (final key in Json.strings(json, 'amenities')) Amenity.parse(key),
      ],
      minNights: Json.integer(json, 'min_nights'),
      cancellationPolicy: CancellationPolicy.parse(
        Json.string(json, 'cancellation_policy'),
      ),
      publishedAt: Json.dateOrNull(json, 'published_at'),
      missingForPublication: Json.strings(json, 'missing_for_publication'),
      lockVersion: Json.integer(json, 'lock_version'),
      unitId: Json.stringOrNull(json, 'unit_id'),
      photos: [
        for (final entry in Json.list(json['photos'] ?? const [], 'photos'))
          ListingPhoto.fromJson(Json.object(entry, 'photo')),
      ],
    );
  }

  String get name => title ?? 'Annonce sans titre';

  bool get isPublished => status == ListingStatus.published;
  bool get isArchived => status == ListingStatus.archived;
  bool get canPublish => status != ListingStatus.published;
  bool get isComplete => missingForPublication.isEmpty;

  String? get where {
    final parts = [?city?.name, ?neighbourhood];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  String? get priceText =>
      price == null ? null : '${price!.text} ${kind.unitLabel}';
}

class const LeadCounts({required final int total, required final int fresh}) {
  factory LeadCounts.fromJson(Map<String, Object?> json) => LeadCounts(
    total: Json.integer(json, 'total'),
    fresh: Json.integer(json, 'new'),
  );
}

class const ListingRow({
  required final Listing listing,
  required final LeadCounts leads,
}) {
  factory ListingRow.fromJson(Map<String, Object?> json) => ListingRow(
    listing: Listing.fromJson(json),
    leads: LeadCounts.fromJson(Json.child(json, 'leads')),
  );
}

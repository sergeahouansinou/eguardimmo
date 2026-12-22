import '../../../../core/models/money.dart';
import '../../visits/listings/models/listing.dart';
import '../../visits/listings/models/listing_enums.dart';

class const ReservationUnit({
  required final String ref,
  required final String title,
  required final int capacity,
  required final Money nightly,
  required final int minNights,
  required final String cancellationPolicy,
  final String? city,
}) {
  static ReservationUnit? fromListing(Listing listing) {
    final price = listing.price;
    final capacity = listing.capacity;
    final title = listing.title;
    if (listing.kind != ListingKind.shortStay ||
        listing.status != ListingStatus.published ||
        price == null ||
        capacity == null ||
        title == null) {
      return null;
    }
    return ReservationUnit(
      ref: listing.publicRef,
      title: title,
      city: listing.city?.name,
      capacity: capacity,
      nightly: price,
      minNights: listing.minNights,
      cancellationPolicy: listing.cancellationPolicy.key,
    );
  }

  String get subtitle =>
      [?city, '$capacity voyageur${capacity > 1 ? 's' : ''} max.'].join(' · ');
}

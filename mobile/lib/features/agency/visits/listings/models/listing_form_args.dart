import 'listing.dart';

class const ListingFormArgs({final Listing? listing}) {
  @override
  bool operator ==(Object other) =>
      other is ListingFormArgs && other.listing?.id == listing?.id;

  @override
  int get hashCode => listing?.id.hashCode ?? 0;
}

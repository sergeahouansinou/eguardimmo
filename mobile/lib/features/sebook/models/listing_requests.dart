import 'listing.dart';

/// Photos d'une annonce déjà chargée, ouvertes sur la photo [index].
class const ListingPhotosRequest({
  required final ListingDetail listing,
  final int index = 0,
});

class const ListingReviewsRequest({
  required final String ref,
  required final String title,
  final bool compose = false,
}) {
  @override
  bool operator ==(Object other) =>
      other is ListingReviewsRequest &&
      other.ref == ref &&
      other.title == title;

  @override
  int get hashCode => Object.hash(ref, title);
}

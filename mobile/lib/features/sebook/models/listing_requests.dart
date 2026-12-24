import 'listing.dart';

/// Photos d'une annonce déjà chargée, ouvertes sur la photo [index].
class const ListingPhotosRequest({
  required final ListingDetail listing,
  final int index = 0,
});

/// Avis d'une annonce ou, avec [agency], de l'ensemble des annonces d'une
/// agence (`ref` désigne alors l'agence, `title` son nom).
class const ListingReviewsRequest({
  required final String ref,
  required final String title,
  final bool compose = false,
  final bool agency = false,
}) {
  @override
  bool operator ==(Object other) =>
      other is ListingReviewsRequest &&
      other.ref == ref &&
      other.title == title &&
      other.agency == agency;

  @override
  int get hashCode => Object.hash(ref, title, agency);
}

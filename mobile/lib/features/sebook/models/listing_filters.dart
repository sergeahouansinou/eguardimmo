import '../../../core/utils/formatters.dart';
import 'listing_enums.dart';
import 'place.dart';

class const ListingFilters({
  final String? query,
  final Place? place,
  final ListingKind? kind,
  final ListingCategory? category,
  final int? guests,
  final int? minPriceMajor,
  final int? maxPriceMajor,
  final Set<String> amenities = const {},
  final ListingSort sort = ListingSort.relevance,
}) {
  static const empty = ListingFilters();
  static const priceCurrency = 'EUR';

  ListingFilters withPlace(Place? value) => copyWith(place: value);

  ListingFilters withCategory(ListingCategory? value) =>
      copyWith(category: value);

  ListingFilters copyWith({
    Object? query = _keep,
    Object? place = _keep,
    Object? kind = _keep,
    Object? category = _keep,
    Object? guests = _keep,
    Object? minPriceMajor = _keep,
    Object? maxPriceMajor = _keep,
    Set<String>? amenities,
    ListingSort? sort,
  }) => ListingFilters(
    query: identical(query, _keep) ? this.query : query as String?,
    place: identical(place, _keep) ? this.place : place as Place?,
    kind: identical(kind, _keep) ? this.kind : kind as ListingKind?,
    category: identical(category, _keep)
        ? this.category
        : category as ListingCategory?,
    guests: identical(guests, _keep) ? this.guests : guests as int?,
    minPriceMajor: identical(minPriceMajor, _keep)
        ? this.minPriceMajor
        : minPriceMajor as int?,
    maxPriceMajor: identical(maxPriceMajor, _keep)
        ? this.maxPriceMajor
        : maxPriceMajor as int?,
    amenities: amenities ?? this.amenities,
    sort: sort ?? this.sort,
  );

  static const Object _keep = Object();

  int get activeCount =>
      (query == null ? 0 : 1) +
      (place == null ? 0 : 1) +
      (kind == null ? 0 : 1) +
      (category == null ? 0 : 1) +
      (guests == null ? 0 : 1) +
      (minPriceMajor == null && maxPriceMajor == null ? 0 : 1) +
      (amenities.isEmpty ? 0 : 1) +
      (sort == ListingSort.relevance ? 0 : 1);

  Map<String, Object?> toQuery() {
    final factor = _factor;
    return {
      'q': ?query,
      'kind': ?kind?.wire,
      'place': ?place?.slug,
      'category': ?category?.wire,
      'guests': ?guests,
      'min_price': ?(minPriceMajor == null ? null : minPriceMajor! * factor),
      'max_price': ?(maxPriceMajor == null ? null : maxPriceMajor! * factor),
      if (amenities.isNotEmpty) 'amenities[]': (amenities.toList()..sort()),
      if (sort != ListingSort.relevance) 'sort': sort.wire,
    };
  }

  static int get _factor {
    var factor = 1;
    for (var i = 0; i < Formatters.decimalsFor(priceCurrency); i++) {
      factor *= 10;
    }
    return factor;
  }
}

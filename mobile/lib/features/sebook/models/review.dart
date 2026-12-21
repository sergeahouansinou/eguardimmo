import '../../../core/utils/json_reader.dart';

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

enum ReviewStatus(final String wire) {
  pending('pending'),
  published('published'),
  rejected('rejected');

  static ReviewStatus parse(String wire) => values.firstWhere(
    (status) => status.wire == wire,
    orElse: () => throw FormatException('Statut d’avis inconnu : $wire'),
  );
}

enum ReviewFilter(final String label, final int? rating) {
  all('Tous', null),
  five('5 étoiles', 5),
  four('4 étoiles', 4),
  threeOrLess('3 et moins', 3);

  bool accepts(int stars) => switch (this) {
    all => true,
    threeOrLess => stars <= 3,
    _ => stars == rating,
  };
}

enum ReviewSort(final String wire, final String label) {
  recent('recent', 'Plus récents'),
  top('top', 'Mieux notés'),
}

class const ListingReview({
  required final String id,
  required final String authorName,
  required final int rating,
  required final String? comment,
  required final bool verifiedStay,
  required final DateTime createdAt,
  final ReviewStatus? status,
}) {
  factory ListingReview.fromJson(Map<String, Object?> json) => ListingReview(
    id: Json.string(json, 'id'),
    authorName: Json.string(json, 'author_name'),
    rating: Json.integer(json, 'rating'),
    comment: Json.stringOrNull(json, 'comment'),
    verifiedStay: Json.boolean(json, 'verified_stay'),
    createdAt: Json.date(json, 'created_at'),
    status: json['status'] == null
        ? null
        : ReviewStatus.parse(Json.string(json, 'status')),
  );

  String get initials {
    final letters = authorName
        .split(RegExp(r'[\s.]+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.substring(0, 1).toUpperCase());
    return letters.join();
  }

  bool get awaitingModeration => status == ReviewStatus.pending;
}

class const ReviewSummary({
  required final double? average,
  required final int count,
  required final Map<int, int> distribution,
}) {
  static const empty = ReviewSummary(average: null, count: 0, distribution: {});

  factory ReviewSummary.fromJson(Map<String, Object?> json) {
    final raw = Json.child(json, 'distribution');
    final average = json['average'];
    if (average != null && average is! num) {
      throw const FormatException('« average » : nombre ou null attendu');
    }
    return ReviewSummary(
      average: (average as num?)?.toDouble(),
      count: Json.integer(json, 'count'),
      distribution: {
        for (final stars in const [5, 4, 3, 2, 1])
          stars: Json.integerOrNull(raw, '$stars') ?? 0,
      },
    );
  }

  int countOf(int stars) => distribution[stars] ?? 0;

  int countFor(ReviewFilter filter) => switch (filter) {
    ReviewFilter.all => count,
    ReviewFilter.threeOrLess => countOf(3) + countOf(2) + countOf(1),
    _ => countOf(filter.rating ?? 0),
  };

  double share(int stars) => count == 0 ? 0 : countOf(stars) / count;
}

class const ReviewsPage({
  required final List<ListingReview> items,
  required final String? nextCursor,
  required final ReviewSummary summary,
}) {
  factory ReviewsPage.fromBody(Object? body) {
    final root = Json.object(body, 'avis');
    final meta = Json.child(root, 'meta');
    return ReviewsPage(
      items: [
        for (final entry in Json.dataList(root, 'avis'))
          ListingReview.fromJson(Json.object(entry, 'avis')),
      ],
      nextCursor: Json.stringOrNull(meta, 'next_cursor'),
      summary: ReviewSummary.fromJson(Json.child(meta, 'summary')),
    );
  }

  bool get hasMore => nextCursor != null;
}

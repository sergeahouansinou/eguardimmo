abstract final class ReviewFixtures() {
  static Map<String, Object?> review({
    String id = '0b4d3d6e-0000-4000-8000-000000000001',
    String author = 'Marie L.',
    int rating = 5,
    String? comment = 'Conforme aux photos, quartier calme.',
    bool verified = true,
    String createdAt = '2026-11-08T10:00:00+00:00',
    String? status,
  }) => {
    'id': id,
    'author_name': author,
    'rating': rating,
    'comment': comment,
    'verified_stay': verified,
    'created_at': createdAt,
    'status': ?status,
  };

  static Map<String, Object?> page(
    List<Map<String, Object?>> items, {
    String? next,
    double? average = 4.4,
    int count = 8,
    Map<String, int> distribution = const {
      '5': 4,
      '4': 3,
      '3': 1,
      '2': 0,
      '1': 0,
    },
  }) => {
    'data': items,
    'meta': {
      'next_cursor': next,
      'summary': {
        'average': average,
        'count': count,
        'distribution': distribution,
      },
    },
  };

  static Map<String, Object?> photo(int position) => {
    'id': '7c1d0000-0000-4000-8000-00000000000$position',
    'url':
        'http://fake.test/api/v1/marketplace/listings/k3m7q9x2v8nb/photos/$position',
    'position': position,
  };
}

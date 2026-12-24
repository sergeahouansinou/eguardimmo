import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/city_option.dart';
import '../models/listing.dart';
import '../models/listing_draft.dart';
import '../models/listings_page.dart';

class const ListingsQuery({
  final ListingView view = ListingView.all,
  final String search = '',
  final String sort = 'created_at',
  final bool descending = true,
}) {
  ListingsQuery copyWith({
    ListingView? view,
    String? search,
    String? sort,
    bool? descending,
  }) => ListingsQuery(
    view: view ?? this.view,
    search: search ?? this.search,
    sort: sort ?? this.sort,
    descending: descending ?? this.descending,
  );

  @override
  bool operator ==(Object other) =>
      other is ListingsQuery &&
      other.view == view &&
      other.search == search &&
      other.sort == sort &&
      other.descending == descending;

  @override
  int get hashCode => Object.hash(view, search, sort, descending);
}

class const ListingsService(final ApiClient _api) {
  static const pageSize = 25;

  Future<ListingsPage> overview(
    String organization,
    ListingsQuery query, {
    required int page,
  }) async => ListingsPage.fromJson(
    Json.object(
      await _api.get(
        '${_listings(organization)}/overview',
        query: {
          'view': query.view.key,
          if (query.search.trim().isNotEmpty) 'q': query.search.trim(),
          'sort': query.sort,
          'direction': query.descending ? 'desc' : 'asc',
          'page': page,
          'per_page': pageSize,
        },
      ),
      'annonces',
    ),
  );

  Future<Listing> listing(String organization, String id) async =>
      Listing.fromJson(
        Json.data(await _api.get(_one(organization, id)), 'annonce'),
      );

  Future<Listing?> listingForUnit(String organization, String unitId) async {
    final rows = Json.dataList(
      await _api.get(
        _listings(organization),
        query: {'unit_id': PathIds.uuid(unitId), 'per_page': 100},
      ),
      'annonces',
    );
    for (final entry in rows) {
      final listing = Listing.fromJson(Json.object(entry, 'annonce'));
      if (!listing.isArchived) return listing;
    }
    return null;
  }

  Future<Listing> create(String organization, ListingDraft draft) async =>
      Listing.fromJson(
        Json.data(
          await _api.post(
            _listings(organization),
            body: draft.toJson(creation: true),
          ),
          'annonce',
        ),
      );

  Future<Listing> update(
    String organization,
    String id,
    ListingDraft draft, {
    required int lockVersion,
  }) async => Listing.fromJson(
    Json.data(
      await _api.patch(
        _one(organization, id),
        body: draft.toJson(lockVersion: lockVersion),
      ),
      'annonce',
    ),
  );

  Future<void> publish(
    String organization,
    String id, {
    required int lockVersion,
  }) async {
    await _api.post(
      '${_one(organization, id)}/publish',
      body: {'lock_version': lockVersion},
    );
  }

  Future<void> archive(
    String organization,
    String id, {
    required int lockVersion,
  }) async {
    await _api.post(
      '${_one(organization, id)}/archive',
      body: {'lock_version': lockVersion},
    );
  }

  Future<List<CityOption>> cities(String organization, String query) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_listings(organization)}/cities',
        query: {'q': query.trim()},
      ),
      'villes',
    ))
      CityOption.fromJson(Json.object(entry, 'ville')),
  ];

  Future<String> currency(String organization) async => Json.string(
    Json.data(
      await _api.get('/org/${PathIds.segment(organization)}'),
      'organisation',
    ),
    'currency',
  );

  String _listings(String organization) =>
      '/org/${PathIds.segment(organization)}/listings';

  String _one(String organization, String id) =>
      '${_listings(organization)}/${PathIds.uuid(id)}';
}

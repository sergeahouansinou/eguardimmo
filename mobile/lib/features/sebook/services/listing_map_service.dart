import 'package:dio/dio.dart';

import '../../../core/services/api_client.dart';
import '../models/listing_filters.dart';
import '../models/map_bounds.dart';
import '../models/map_page.dart';

/// `GET /marketplace/listings/map` : lecture publique des épingles d'une zone.
class const ListingMapService(final ApiClient _api) {
  Future<MapPage> listings(
    MapBounds bounds,
    ListingFilters filters, {
    CancelToken? cancelToken,
  }) async => MapPage.fromBody(
    await _api.get(
      '/marketplace/listings/map',
      query: {...filters.toQuery(), ...bounds.toQuery()}..remove('sort'),
      cancelToken: cancelToken,
    ),
  );
}

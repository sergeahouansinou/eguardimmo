import 'package:dio/dio.dart';

import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';
import '../models/agency.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';
import '../models/listing_report.dart';

/// `/api/v1/marketplace/agencies` : annuaire public des agences, leurs
/// annonces et le signalement d'une agence.
class const AgenciesService(final ApiClient _api) {
  static const pageSize = 12;
  static const minQueryLength = 2;
  static const maxQueryLength = 80;

  Future<AgencyPage> agencies({
    String query = '',
    String? zone,
    String? after,
    CancelToken? cancelToken,
  }) async => AgencyPage.fromBody(
    await _api.get(
      '/marketplace/agencies',
      query: {
        if (query.length >= minQueryLength) 'q': query,
        'zone': ?zone,
        'per_page': pageSize,
        'after': ?after,
      },
      cancelToken: cancelToken,
    ),
  );

  Future<List<AgencyZone>> zones() async => [
    for (final entry in Json.dataList(
      await _api.get('/marketplace/agency-zones'),
      '/marketplace/agency-zones',
    ))
      AgencyZone.fromJson(Json.object(entry, 'zone')),
  ];

  Future<AgencyDetail> agency(String ref) async => AgencyDetail.fromJson(
    Json.data(await _api.get('/marketplace/agencies/$ref'), 'agence'),
  );

  Future<ListingPage> listings(
    String ref, {
    ListingKind? kind,
    String? after,
  }) async => ListingPage.fromBody(
    await _api.get(
      '/marketplace/agencies/$ref/listings',
      query: {'kind': ?kind?.wire, 'per_page': pageSize, 'after': ?after},
    ),
  );

  Future<void> report(
    String ref, {
    required ReportReason reason,
    required String details,
  }) async {
    await _api.post(
      '/marketplace/agencies/$ref/reports',
      body: {
        'target': ReportTarget.agency.wire,
        'reason': reason.wire,
        if (details.isNotEmpty) 'details': details,
      },
    );
  }
}

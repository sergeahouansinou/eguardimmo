import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/lease_movements.dart';
import '../models/line_filters.dart';

/// Situation comptable d'un bail : synthèse et mouvements paginés.
class const LeaseAccountingService(final ApiClient _api) {
  static const pageSize = 25;

  Future<LeaseMovements> movements(
    String organization,
    String lease, {
    required String currency,
    required DateTime from,
    required DateTime to,
    SideFilter? side,
    Lettering lettering = Lettering.all,
    String query = '',
    int page = 1,
  }) async => LeaseMovements.fromBody(
    await _api.get(
      '${_base(organization, lease)}/movements',
      query: {
        ..._period(currency, from, to),
        'page': page,
        'per_page': pageSize,
        if (side != null) 'movement': side.key,
        if (lettering != Lettering.all) 'lettering': lettering.key,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    ),
  );

  static Map<String, Object?> _period(
    String currency,
    DateTime from,
    DateTime to,
  ) => {
    'currency': currency,
    'from': Formatters.isoDate(from),
    'to': Formatters.isoDate(to),
  };

  static String _base(String organization, String lease) =>
      '/org/${PathIds.segment(organization)}/accounting/leases/${PathIds.uuid(lease)}';
}

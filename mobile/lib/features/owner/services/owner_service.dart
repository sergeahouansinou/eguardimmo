import '../../../core/services/api_client.dart';
import '../../../core/utils/cursor_pages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/owner_access.dart';
import '../models/owner_document.dart';
import '../models/owner_home.dart';
import '../models/owner_mandate.dart';
import '../models/owner_payout.dart';
import '../models/owner_rent.dart';
import '../models/owner_statement.dart';
import '../models/owner_unit.dart';

class const OwnerService(final ApiClient _api) {
  Future<List<OwnerAccess>> agencies() async => [
    for (final entry in Json.dataList(
      await _api.get('/owner/agencies'),
      'accès',
    ))
      OwnerAccess.fromJson(Json.object(entry, 'accès')),
  ];

  Future<OwnerHome> home(String agencyId) async => OwnerHome.fromJson(
    Json.data(
      await _api.get('/owner/home', query: {'agency': agencyId}),
      'accueil',
    ),
  );

  Future<PayoutsPage> payouts(String agencyId) async {
    List<UpcomingPayout> upcoming = const [];
    final items = await CursorPages.collect((cursor) async {
      final body = await _api.get(
        '/owner/payouts',
        query: {
          'agency': agencyId,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      );
      if (cursor == null) {
        upcoming = [
          for (final entry in Json.list(
            Json.object(body, 'reversements')['upcoming'],
            'upcoming',
          ))
            UpcomingPayout.fromJson(Json.object(entry, 'reversement prévu')),
        ];
      }
      return CursorPages.parse(body, 'reversements', OwnerPayout.fromJson);
    });
    return PayoutsPage(items: items, upcoming: upcoming);
  }

  Future<OwnerStatement> statement(
    String agencyId, {
    required DateTime from,
    required DateTime to,
  }) async => OwnerStatement.fromJson(
    Json.data(
      await _api.get(
        '/owner/statement',
        query: {
          'agency': agencyId,
          'from': Formatters.isoDate(from),
          'to': Formatters.isoDate(to),
        },
      ),
      'relevé',
    ),
  );

  Future<List<OwnerUnit>> properties(String agencyId) =>
      _all('/owner/properties', agencyId, OwnerUnit.fromJson);

  Future<OwnerUnit> property(String unitId) async => OwnerUnit.fromJson(
    Json.data(
      await _api.get('/owner/properties/${PathIds.uuid(unitId)}'),
      'bien',
    ),
  );

  Future<RentMonth> rentMonth(
    String agencyId,
    String mandantName,
    DateTime month,
  ) async => RentMonth.fromJson(
    Json.data(
      await _api.get(
        '/owner/rent/${Formatters.isoDate(month).substring(0, 7)}',
        query: {'agency': agencyId},
      ),
      'loyers du mois',
    ),
    month: month,
    agencyId: agencyId,
    mandantName: mandantName,
  );

  Future<OwnerMandate> mandate(String mandateId) async => OwnerMandate.fromJson(
    Json.data(
      await _api.get('/owner/mandates/${PathIds.uuid(mandateId)}'),
      'mandat',
    ),
  );

  Future<List<OwnerMandate>> mandates(String agencyId) =>
      _all('/owner/mandates', agencyId, OwnerMandate.fromJson);

  Future<MandateEndRequest> requestMandateEnd(
    String mandateId, {
    String? reason,
  }) async => MandateEndRequest.fromJson(
    Json.data(
      await _api.post(
        '/owner/mandates/${PathIds.uuid(mandateId)}/end-request',
        body: {if (reason != null && reason.isNotEmpty) 'reason': reason},
      ),
      'demande de fin de mandat',
    ),
  );

  Future<MandateEndRequest> cancelMandateEnd(String mandateId) async =>
      MandateEndRequest.fromJson(
        Json.data(
          await _api.delete(
            '/owner/mandates/${PathIds.uuid(mandateId)}/end-request',
          ),
          'demande de fin de mandat',
        ),
      );

  Future<List<OwnerDocument>> documents(String agencyId) =>
      _all('/owner/documents', agencyId, OwnerDocument.fromJson);

  Future<List<T>> _all<T>(
    String path,
    String agencyId,
    T Function(Map<String, Object?> entry) read,
  ) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        path,
        query: {
          'agency': agencyId,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      path,
      read,
    ),
  );
}

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../visits/listings/models/listing.dart';
import '../models/reservation.dart';
import '../models/reservation_draft.dart';
import '../models/reservation_quote.dart';
import '../models/reservation_status.dart';
import '../models/reservation_unit.dart';

class const ReservationsService(final ApiClient _api) {
  Future<List<Reservation>> all(String organization) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        _bookings(organization),
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      'réservations',
      Reservation.fromJson,
    ),
  );

  Future<Reservation> one(String organization, String id) async =>
      Reservation.fromJson(
        Json.data(await _api.get(_one(organization, id)), 'réservation'),
      );

  Future<List<ReservationUnit>> units(String organization) async {
    final listings = await CursorPages.collect(
      (cursor) async => CursorPages.parse(
        await _api.get(
          '/org/${PathIds.segment(organization)}/listings',
          query: {
            'status': 'published',
            'per_page': CursorPages.pageSize,
            'cursor': ?cursor,
          },
        ),
        'annonces',
        Listing.fromJson,
      ),
    );
    return [
      for (final listing in listings) ?ReservationUnit.fromListing(listing),
    ];
  }

  Future<ReservationQuote> quote(
    String organization,
    ReservationDraft draft,
  ) async => ReservationQuote.fromJson(
    Json.data(
      await _api.post(
        '${_bookings(organization)}/quote',
        body: draft.toQuoteJson(),
      ),
      'devis',
    ),
  );

  Future<Reservation> create(
    String organization,
    ReservationDraft draft, {
    required String idempotencyKey,
  }) async => Reservation.fromJson(
    Json.data(
      await _api.post(
        _bookings(organization),
        body: draft.toJson(),
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'réservation',
    ),
  );

  Future<Reservation> cancel(
    String organization,
    String id,
    CancelReason reason,
  ) async => Reservation.fromJson(
    Json.data(
      await _api.post(
        '${_one(organization, id)}/cancel',
        body: {'reason': reason.key},
      ),
      'réservation',
    ),
  );

  Future<Reservation> markPaid(String organization, String id) async =>
      Reservation.fromJson(
        Json.data(
          await _api.post('${_one(organization, id)}/mark-paid'),
          'réservation',
        ),
      );

  String _bookings(String organization) =>
      '/org/${PathIds.segment(organization)}/bookings';

  String _one(String organization, String id) =>
      '${_bookings(organization)}/${PathIds.uuid(id)}';
}

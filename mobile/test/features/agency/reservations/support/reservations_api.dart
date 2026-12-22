import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const confirmedId = '01a1ef81-b000-7000-8000-000000000089';
const pendingAgencyId = '01a1ef81-b000-7000-8000-000000000098';
const pendingTravelerId = '01a1ef81-b000-7000-8000-000000000096';
const cancelledId = '01a1ef81-b000-7000-8000-000000000085';
const completedId = '01a1ef81-b000-7000-8000-000000000091';
const createdId = '01a1ef81-b000-7000-8000-000000000099';
const boissyRef = 'abcdefghjkmn';
const carrieresRef = 'bcdefghjkmnp';

Object? reservationsFixture(String name) =>
    apiFixture('agency/reservations/$name');

ApiException reservationsProblem(String name, int status) =>
    apiProblem('agency/reservations/$name', status: status);

/// Serveur simulé des réservations : lectures par fixtures, écritures
/// enregistrées dans [writes]. `script` impose la réponse suivante d'une route
/// (`METHODE /chemin`), consommée dans l'ordre.
class ReservationsApi() {
  Object? list = reservationsFixture('list');
  Object? units = reservationsFixture('units');
  Object? quote = reservationsFixture('quote');
  Object? created = reservationsFixture('created');
  Object? cancelled = reservationsFixture('cancelled');
  Object? paid = reservationsFixture('paid');
  final Map<String, Object?> details = {
    confirmedId: reservationsFixture('detail_confirmed'),
    pendingAgencyId: reservationsFixture('detail_pending_agency'),
    pendingTravelerId: reservationsFixture('detail_pending_traveler'),
    cancelledId: reservationsFixture('detail_cancelled'),
    completedId: reservationsFixture('detail_completed'),
    createdId: reservationsFixture('created'),
  };
  String roles = 'agency/roles_manager';
  final Map<String, List<Object?>> script = {};
  final List<RecordedCall> writes = [];
  final List<RecordedCall> reads = [];

  List<RecordedCall> writesTo(String suffix) => [
    for (final call in writes)
      if (call.path.endsWith(suffix)) call,
  ];

  Map<String, Object?> bodyOf(RecordedCall call) =>
      call.body! as Map<String, Object?>;

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final isWrite = call.method != 'GET';
    (isWrite ? writes : reads).add(call);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return switch (call.method) {
      'GET' => _read(rest),
      'POST' when rest == '/bookings/quote' => quote,
      'POST' when rest == '/bookings' => created,
      'POST' when rest.endsWith('/cancel') => cancelled,
      'POST' when rest.endsWith('/mark-paid') => paid,
      _ => null,
    };
  }

  Object? _read(String rest) {
    if (rest == '/bookings') return list;
    if (rest == '/listings') return units;
    if (rest.startsWith('/bookings/')) {
      return details[rest.substring('/bookings/'.length)];
    }
    return switch (rest) {
      '' => apiFixture('agency/visits/organization'),
      '/roles' => apiFixture(roles),
      _ => agencyApi(RecordedCall('GET', '/org/$agencyOrgId$rest')),
    };
  }
}

import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/reservation.dart';
import '../models/reservation_status.dart';
import '../services/reservations_service.dart';

class ReservationViewModel(
  final ReservationsService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<Reservation> with IdempotentWrites<Reservation> {
  @override
  Future<Reservation> fetch() => _service.one(organization, id);

  Future<WriteResult> markPaid() =>
      _act('mark-paid', () => _service.markPaid(organization, id));

  Future<WriteResult> cancel(CancelReason reason) => _act(
    'cancel:${reason.key}',
    () => _service.cancel(organization, id, reason),
  );

  Future<WriteResult> _act(
    String fingerprint,
    Future<Reservation> Function() send,
  ) async {
    final result = await write(fingerprint, (_) async {
      await send();
    });
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}

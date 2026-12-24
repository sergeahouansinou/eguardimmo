import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/last_traveler.dart';
import '../models/reservation.dart';
import '../models/reservation_draft.dart';
import '../models/reservation_quote.dart';
import '../models/reservation_unit.dart';
import '../services/reservations_service.dart';

class ReservationFormViewModel(
  final ReservationsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<ReservationUnit>>
    with IdempotentWrites<List<ReservationUnit>> {
  ReservationQuote? _quote;
  String? _quoteError;
  bool _quoting = false;
  int _quoteTicket = 0;
  Reservation? _created;

  ReservationQuote? get quote => _quote;

  String? get quoteError => _quoteError;

  bool get quoting => _quoting;

  Reservation? get created => _created;

  LastTraveler? get lastTraveler => LastTravelerMemory.of(organization);

  @override
  Future<List<ReservationUnit>> fetch() => _service.units(organization);

  Future<void> refreshQuote(ReservationDraft? draft) async {
    final ticket = ++_quoteTicket;
    if (draft == null) {
      _quote = null;
      _quoteError = null;
      _quoting = false;
      notifySafely();
      return;
    }
    _quoting = true;
    notifySafely();
    try {
      final quote = await _service.quote(organization, draft);
      if (ticket != _quoteTicket) return;
      _quote = quote;
      _quoteError = null;
    } on ApiException catch (error) {
      if (ticket != _quoteTicket || error.cancelled) return;
      _quote = null;
      _quoteError = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Devis impossible', error: error, stack: stack);
      if (ticket != _quoteTicket) return;
      _quote = null;
      _quoteError = AsyncViewModel.genericFailure;
    }
    if (ticket == _quoteTicket) {
      _quoting = false;
      notifySafely();
    }
  }

  Future<WriteResult> submit(ReservationDraft draft) async {
    final result = await write(draft.fingerprint, (key) async {
      _created = await _service.create(
        organization,
        draft,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) {
      LastTravelerMemory.remember(
        organization,
        LastTraveler(
          firstName: draft.firstName.trim(),
          lastName: draft.lastName.trim(),
          email: draft.email.trim(),
          phone: draft.phone.trim(),
          guests: draft.guests,
        ),
      );
    }
    return result;
  }
}

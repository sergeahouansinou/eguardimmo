import '../../../../core/state/async_view_model.dart';
import '../models/reservation.dart';
import '../models/reservation_calendar.dart';
import '../services/reservations_service.dart';

class ReservationCalendarViewModel(
  final ReservationsService _service,
  final String organization,
  final DateTime today, {
  super.logger,
}) extends AsyncViewModel<List<Reservation>> {
  late ReservationMonth _month = ReservationMonth.of(today);
  late DateTime _selected = today;

  ReservationMonth get month => _month;

  DateTime get selected => _selected;

  @override
  Future<List<Reservation>> fetch() => _service.all(organization);

  List<Reservation> get all => state.dataOrNull ?? const [];

  List<Reservation> get selectedStays => _month.staysOn(all, _selected);

  void select(DateTime day) {
    _selected = day;
    notifySafely();
  }

  void previous() => _move(-1);

  void next() => _move(1);

  void goToday() {
    _month = ReservationMonth.of(today);
    _selected = today;
    notifySafely();
  }

  void _move(int months) {
    final target = _month.shifted(months);
    if (months < 0 ? !_month.hasPrevious : !_month.hasNext) return;
    _month = target;
    _selected = target.first;
    notifySafely();
  }
}

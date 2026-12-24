import '../../../../core/state/async_view_model.dart';
import '../models/reservation.dart';
import '../models/reservation_filter.dart';
import '../models/reservation_stats.dart';
import '../models/reservation_status.dart';
import '../services/reservations_service.dart';

typedef ReservationUnitChoice = ({String ref, String title});

class ReservationsViewModel(
  final ReservationsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<Reservation>> {
  ReservationFilter _filter = const ReservationFilter();

  ReservationFilter get filter => _filter;

  @override
  Future<List<Reservation>> fetch() => _service.all(organization);

  List<Reservation> get all => state.dataOrNull ?? const [];

  List<Reservation> get visible => _filter.apply(all);

  List<ReservationUnitChoice> get units {
    final seen = <String>{};
    return [
      for (final r in all)
        if (r.listing != null && seen.add(r.listing!.ref))
          (ref: r.listing!.ref, title: r.listing!.title),
    ];
  }

  ReservationStats statsAt(DateTime today) => ReservationStats.of(all, today);

  void setStatus(ReservationStatus? status) {
    _filter = _filter.copyWith(status: status);
    notifySafely();
  }

  void setUnit(String? unitRef) {
    _filter = _filter.copyWith(unitRef: unitRef);
    notifySafely();
  }

  void search(String query) {
    _filter = _filter.copyWith(query: query);
    notifySafely();
  }
}

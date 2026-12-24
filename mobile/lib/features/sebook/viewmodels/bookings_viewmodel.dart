import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../models/booking.dart';
import '../models/booking_filter.dart';
import '../models/money.dart';
import '../services/bookings_service.dart';

class const CancelOutcome({final String? error, final Money? refund}) {
  bool get succeeded => error == null;
}

class BookingsViewModel(
  final BookingsService _service, {
  super.logger,
  DateTime Function()? now,
}) extends AsyncViewModel<List<Booking>> {
  this : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final Set<String> _cancelling = {};

  DateTime get today {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  List<Booking> get upcoming => _sorted(
    (state.dataOrNull ?? const []).where((b) => b.isUpcoming(today)),
    ascending: true,
  );

  List<Booking> get past => _sorted(
    (state.dataOrNull ?? const []).where((b) => !b.isUpcoming(today)),
    ascending: false,
  );

  /// Réservations dont le paiement reste à finaliser et dont l'échéance n'est
  /// pas passée : le serveur libère les dates à l'expiration.
  List<Booking> get payable => [
    for (final booking in state.dataOrNull ?? const <Booking>[])
      if (booking.isPayable(_now())) booking,
  ];

  /// Historique dans l'ordre du serveur (la plus récente d'abord), filtré par
  /// statut puis par recherche sur le titre, la ville et l'hôte.
  List<Booking> history(BookingFilter filter, String query) {
    final needle = query.trim().toLowerCase();
    return [
      for (final booking in state.dataOrNull ?? const <Booking>[])
        if (filter.accepts(booking) && _matches(booking, needle)) booking,
    ];
  }

  bool isCancelling(String id) => _cancelling.contains(id);

  static bool _matches(Booking booking, String needle) {
    if (needle.isEmpty) return true;
    final listing = booking.listing;
    final haystack = [
      listing?.title,
      listing?.city,
      listing?.hostName,
    ].whereType<String>().join(' ').toLowerCase();
    return haystack.contains(needle);
  }

  @override
  Future<List<Booking>> fetch() => _service.list();

  Future<CancelOutcome> cancel(Booking booking) async {
    if (!_cancelling.add(booking.id)) return const CancelOutcome();
    notifySafely();
    try {
      final updated = await _service.cancel(booking.id);
      final current = state.dataOrNull;
      if (current != null) {
        replaceData([
          for (final entry in current) entry.id == updated.id ? updated : entry,
        ]);
      }
      return CancelOutcome(refund: updated.refund);
    } on ApiException catch (error) {
      return CancelOutcome(error: error.message);
    } on Exception catch (error, stack) {
      logger.error('Annulation impossible', error: error, stack: stack);
      return const CancelOutcome(error: AsyncViewModel.genericFailure);
    } finally {
      _cancelling.remove(booking.id);
      notifySafely();
    }
  }

  List<Booking> _sorted(Iterable<Booking> bookings, {required bool ascending}) {
    final list = bookings.toList()
      ..sort((a, b) => a.checkIn.compareTo(b.checkIn));
    return ascending ? list : list.reversed.toList();
  }
}

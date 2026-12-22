import 'booking.dart';

/// Filtres de statut de l'historique des réservations.
enum BookingFilter(final String label, final BookingStatus? status) {
  all('Toutes', null),
  pendingPayment('À payer', BookingStatus.pendingPayment),
  confirmed('Confirmées', BookingStatus.confirmed),
  completed('Terminées', BookingStatus.completed),
  cancelled('Annulées', BookingStatus.cancelled);

  bool accepts(Booking booking) => status == null || booking.status == status;
}

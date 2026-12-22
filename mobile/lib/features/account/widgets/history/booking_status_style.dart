import '../../../../core/widgets/planche/planche.dart';
import '../../../sebook/models/booking.dart';

extension BookingStatusStyle on BookingStatus {
  String get shortLabel => switch (this) {
    BookingStatus.pendingPayment => 'À payer',
    BookingStatus.confirmed => 'Confirmée',
    BookingStatus.completed => 'Terminée',
    BookingStatus.cancelled => 'Annulée',
  };

  PlancheTone get tone => switch (this) {
    BookingStatus.pendingPayment => PlancheTone.warning,
    BookingStatus.confirmed => PlancheTone.ok,
    BookingStatus.completed => PlancheTone.neutral,
    BookingStatus.cancelled => PlancheTone.danger,
  };
}

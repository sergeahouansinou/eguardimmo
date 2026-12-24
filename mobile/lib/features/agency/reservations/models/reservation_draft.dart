import '../display/reservation_format.dart';

class const ReservationDraft({
  required final String listingRef,
  required final DateTime checkIn,
  required final DateTime checkOut,
  required final int guests,
  final int? nightlyMinor,
  final String firstName = '',
  final String lastName = '',
  final String email = '',
  final String phone = '',
  final String notes = '',
}) {
  Map<String, Object?> toQuoteJson() => {
    'listing_ref': listingRef,
    'check_in': ReservationFormat.isoDay(checkIn),
    'check_out': ReservationFormat.isoDay(checkOut),
    'guests': guests,
    'nightly_price_minor': ?nightlyMinor,
  };

  Map<String, Object?> toJson() => {
    ...toQuoteJson(),
    'first_name': firstName.trim(),
    'last_name': lastName.trim(),
    'email': email.trim(),
    if (phone.trim().isNotEmpty) 'phone': phone.trim(),
    if (notes.trim().isNotEmpty) 'notes': notes.trim(),
  };

  String get fingerprint =>
      toJson().entries.map((e) => '${e.key}=${e.value}').join('&');
}

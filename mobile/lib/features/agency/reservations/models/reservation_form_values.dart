import '../../../../core/utils/amount_input.dart';
import 'reservation_draft.dart';
import 'reservation_unit.dart';

enum ReservationField(final String serverKey) {
  firstName('first_name'),
  lastName('last_name'),
  email('email'),
  checkIn('check_in'),
  checkOut('check_out'),
  price('nightly_price_minor'),
  guests('guests'),
  phone('phone'),
  notes('notes'),
  unit('listing_ref');

  static ReservationField? fromServer(String key) {
    for (final field in values) {
      if (field.serverKey == key) return field;
    }
    return null;
  }
}

class const ReservationFormValues({
  required final ReservationUnit unit,
  required final int guests,
  final String firstName = '',
  final String lastName = '',
  final String email = '',
  final String phone = '',
  final String notes = '',
  final String price = '',
  final DateTime? checkIn,
  final DateTime? checkOut,
}) {
  static const maxNightlyMinor = 100000000;
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _phone = RegExp(r'^[0-9+().\s-]{6,30}$');

  int? get priceMinor {
    final minor = AmountInput.parseMinor(price.trim(), unit.nightly.currency);
    return minor == null || minor <= 0 || minor > maxNightlyMinor
        ? null
        : minor;
  }

  /// Le prix proposé n'est envoyé que s'il diffère de celui de l'annonce : le
  /// serveur tarife sinon au prix de l'annonce.
  int? get negotiatedMinor {
    final minor = priceMinor;
    return minor == null || minor == unit.nightly.minor ? null : minor;
  }

  Map<ReservationField, String> errors(DateTime today) {
    final limit = DateTime(today.year + 2, today.month, today.day);
    final arrival = checkIn;
    final departure = checkOut;
    return {
      if (firstName.trim().isEmpty)
        ReservationField.firstName:
            'Renseignez le prénom, le nom et une adresse e-mail valide.',
      if (lastName.trim().isEmpty)
        ReservationField.lastName:
            'Renseignez le prénom, le nom et une adresse e-mail valide.',
      if (!_email.hasMatch(email.trim()))
        ReservationField.email:
            'Renseignez le prénom, le nom et une adresse e-mail valide.',
      if (arrival == null)
        ReservationField.checkIn: 'Choisissez la date d’arrivée.'
      else if (arrival.isBefore(today))
        ReservationField.checkIn:
            'La date d’arrivée ne peut pas être antérieure à aujourd’hui.'
      else if (!arrival.isBefore(limit))
        ReservationField.checkIn:
            'La date d’arrivée doit être dans moins de deux ans.',
      if (departure == null)
        ReservationField.checkOut: 'Choisissez la date de départ.'
      else if (arrival != null && !departure.isAfter(arrival))
        ReservationField.checkOut:
            'Le départ doit être postérieur à l’arrivée.',
      if (priceMinor == null)
        ReservationField.price: 'Indiquez un prix par nuit supérieur à zéro.',
      if (phone.trim().isNotEmpty && !_phone.hasMatch(phone.trim()))
        ReservationField.phone: 'Indiquez un numéro de téléphone valide.',
    };
  }

  /// Message unique sous le séjour, dans l'ordre de la maquette.
  String? message(DateTime today) {
    final all = errors(today);
    for (final field in const [
      ReservationField.firstName,
      ReservationField.lastName,
      ReservationField.email,
      ReservationField.checkIn,
      ReservationField.checkOut,
      ReservationField.price,
      ReservationField.phone,
    ]) {
      final text = all[field];
      if (text != null) return text;
    }
    return null;
  }

  bool get canQuote {
    final arrival = checkIn;
    final departure = checkOut;
    return arrival != null &&
        departure != null &&
        departure.isAfter(arrival) &&
        priceMinor != null;
  }

  ReservationDraft? quoteDraft(DateTime today) {
    final arrival = checkIn;
    final departure = checkOut;
    if (!canQuote || arrival == null || departure == null) return null;
    if (arrival.isBefore(today)) return null;
    return ReservationDraft(
      listingRef: unit.ref,
      checkIn: arrival,
      checkOut: departure,
      guests: guests,
      nightlyMinor: negotiatedMinor,
    );
  }

  ReservationDraft? draft(DateTime today) {
    final base = quoteDraft(today);
    if (base == null || errors(today).isNotEmpty) return null;
    return ReservationDraft(
      listingRef: base.listingRef,
      checkIn: base.checkIn,
      checkOut: base.checkOut,
      guests: base.guests,
      nightlyMinor: base.nightlyMinor,
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      notes: notes,
    );
  }
}

import 'package:flutter/painting.dart';

import '../../kit/kit_style.dart';

enum ReservationStatus(final String key, final String label) {
  pendingPayment('pending_payment', 'Paiement en attente'),
  confirmed('confirmed', 'Confirmée'),
  completed('completed', 'Terminée'),
  cancelled('cancelled', 'Annulée');

  Color get tone => switch (this) {
    pendingPayment => KitColors.night,
    confirmed => KitColors.okDark,
    completed => KitColors.muted,
    cancelled => KitColors.error,
  };

  static ReservationStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut de réservation inconnu : $value');
  }

  Color get dot => switch (this) {
    pendingPayment => const Color(0xFF7FB8C7),
    confirmed => KitColors.accent,
    completed => KitColors.control,
    cancelled => KitColors.error,
  };

  bool get isLive => this != cancelled;
}

enum ReservationSource(final String key) {
  traveler('traveler'),
  agency('agency');

  static ReservationSource parse(String value) {
    for (final source in values) {
      if (source.key == value) return source;
    }
    throw FormatException('Origine de réservation inconnue : $value');
  }
}

enum CancelReason(final String key, final String label) {
  travelerRequest('traveler_request', 'Demande du voyageur'),
  unitUnavailable('unit_unavailable', 'Hébergement indisponible'),
  other('other', 'Autre motif'),
}

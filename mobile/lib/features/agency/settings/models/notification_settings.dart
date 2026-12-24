import '../../../../core/utils/json_reader.dart';

enum NotificationChannel(
  final String wire,
  final String label,
  final String description,
) {
  email(
    'email',
    'Notifications par e-mail',
    'Message envoyé à l’adresse de chaque membre.',
  ),
  push('push', 'Notifications mobiles', 'Alerte sur l’application eGuardImmo.'),
  inApp(
    'in_app',
    'Notifications dans l’application',
    'Cloche et centre de notifications.',
  ),
}

enum NotificationEvent(
  final String wire,
  final String label,
  final String description,
) {
  lateRent(
    'late_rent',
    'Loyer en retard',
    'Un loyer reste impayé après le délai.',
  ),
  paymentRecorded(
    'payment_recorded',
    'Paiement enregistré',
    'Un règlement est rapproché d’une échéance.',
  ),
  chargesRegularization(
    'charges_regularization_due',
    'Régularisation de charges à faire',
    'Le mois de régularisation approche.',
  ),
  leaseSigned(
    'lease_signed',
    'Bail signé',
    'Toutes les signatures sont recueillies.',
  ),
  certificateRenewal(
    'certificate_renewal',
    'Certificat à renouveler',
    'Un diagnostic ou une attestation arrive à échéance.',
  ),
  interventionRequest(
    'intervention_request',
    'Demande d’intervention reçue',
    'Un locataire signale un incident.',
  ),
}

class const NotificationSettings({
  required final int dueDaysBefore,
  required final int lateDaysAfter,
  required final Map<NotificationChannel, bool> channels,
  required final Map<NotificationEvent, bool> events,
}) {
  factory NotificationSettings.fromJson(Map<String, Object?> json) {
    final channels = Json.child(json, 'channels');
    final events = Json.child(json, 'events');
    return NotificationSettings(
      dueDaysBefore: Json.integer(json, 'due_days_before'),
      lateDaysAfter: Json.integer(json, 'late_days_after'),
      channels: {
        for (final channel in NotificationChannel.values)
          channel: Json.boolean(channels, channel.wire),
      },
      events: {
        for (final event in NotificationEvent.values)
          event: Json.boolean(events, event.wire),
      },
    );
  }

  bool channel(NotificationChannel channel) => channels[channel] ?? false;

  bool event(NotificationEvent event) => events[event] ?? false;

  Map<String, Object?> toJson() => {
    'due_days_before': dueDaysBefore,
    'late_days_after': lateDaysAfter,
    'channels': {
      for (final entry in channels.entries) entry.key.wire: entry.value,
    },
    'events': {for (final entry in events.entries) entry.key.wire: entry.value},
  };
}

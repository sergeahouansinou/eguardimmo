import 'lead_enums.dart';

enum LeadField() {
  listing,
  name,
  email,
  slot,
}

class const LeadFormValues({
  final String? listingId,
  final String name = '',
  final String email = '',
  final String phone = '',
  final LeadSource source = LeadSource.phone,
  final String slot = '',
  final String message = '',
}) {
  static const maxLine = 120;
  static const maxEmail = 190;
  static const maxPhone = 30;
  static const maxMessage = 1000;
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  LeadFormValues copyWith({
    String? listingId,
    String? name,
    String? email,
    String? phone,
    LeadSource? source,
    String? slot,
    String? message,
  }) => LeadFormValues(
    listingId: listingId ?? this.listingId,
    name: name ?? this.name,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    source: source ?? this.source,
    slot: slot ?? this.slot,
    message: message ?? this.message,
  );

  int get requiredRemaining =>
      (listingId == null ? 1 : 0) +
      (name.trim().isEmpty ? 1 : 0) +
      (email.trim().isEmpty ? 1 : 0);

  Map<LeadField, String> get errors => {
    if (listingId == null) LeadField.listing: 'Propriété requise.',
    if (name.trim().isEmpty) LeadField.name: 'Ce champ est requis.',
    if (email.trim().isEmpty)
      LeadField.email: 'Ce champ est requis.'
    else if (!_email.hasMatch(email.trim()))
      LeadField.email: 'Email invalide.',
    if (slot.trim().isEmpty)
      LeadField.slot: 'Indiquez un créneau ou « Flexible ».',
  };

  Map<String, Object?> toBody() => {
    'listing_id': listingId,
    'name': name.trim(),
    'email': email.trim(),
    if (phone.trim().isNotEmpty) 'phone': phone.trim(),
    'source': source.key,
    'requested_slot': slot.trim(),
    if (message.trim().isNotEmpty) 'message': message.trim(),
  };

  static LeadField? fieldOf(String key) => switch (key) {
    'listing_id' => LeadField.listing,
    'name' => LeadField.name,
    'email' => LeadField.email,
    'requested_slot' => LeadField.slot,
    _ => null,
  };
}

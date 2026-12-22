import 'import_results.dart';

/// Une ligne du fichier prête à partir au serveur.
class const ImportRow({
  required final int line,
  required final String lastName,
  required final String firstName,
  required final String email,
  required final String phone,
  final ({String line1, String postalCode, String city})? address,
}) {
  String get displayName =>
      [firstName, lastName].where((part) => part.isNotEmpty).join(' ');

  ImportedPerson get person => ImportedPerson(
    name: displayName,
    detail: email.isNotEmpty ? email : phone,
  );

  Map<String, Object?> toJson(String country) => {
    'kind': 'person',
    'last_name': lastName,
    if (firstName.isNotEmpty) 'first_name': firstName,
    'language': 'fr',
    if (address != null)
      'address': {
        'line1': address!.line1,
        'postal_code': address!.postalCode,
        'city': address!.city,
        'country': country,
      },
    'contact_points': [
      if (email.isNotEmpty) {'type': 'email', 'value': email, 'primary': true},
      if (phone.isNotEmpty) {'type': 'phone', 'value': phone, 'primary': true},
    ],
  };
}

import '../../../../core/utils/formatters.dart';
import 'tenant_party.dart';

/// Saisie du formulaire locataire. Le serveur fait foi : ces contrôles ne
/// servent qu'à éviter un aller-retour inutile.
class const TenantInput({
  required final PartyKind kind,
  final String lastName = '',
  final String firstName = '',
  final String companyName = '',
  final DateTime? birthDate,
  final String email = '',
  final String phone = '',
  final String profession = '',
  final String note = '',
  final String addressLine1 = '',
  final String addressLine2 = '',
  final String postalCode = '',
  final String city = '',
  final IdentifierScheme? idScheme,
  final String idNumber = '',
  final String language = 'fr',
}) {
  factory TenantInput.from(TenantProfile profile) => TenantInput(
    kind: profile.kind,
    lastName: profile.lastName ?? '',
    firstName: profile.firstName ?? '',
    companyName: profile.companyName ?? '',
    birthDate: profile.birthDate,
    email: profile.primary(ContactType.email)?.value ?? '',
    phone: profile.primary(ContactType.phone)?.value ?? '',
    profession: profile.profession ?? '',
    note: profile.note ?? '',
    addressLine1: profile.address?.line1 ?? '',
    addressLine2: profile.address?.line2 ?? '',
    postalCode: profile.address?.postalCode ?? '',
    city: profile.address?.city ?? '',
    language: profile.language,
  );

  bool get hasAddress =>
      addressLine1.trim().isNotEmpty ||
      postalCode.trim().isNotEmpty ||
      city.trim().isNotEmpty;

  Map<String, Object?> identity() => switch (kind) {
    PartyKind.company => {'company_name': companyName.trim()},
    PartyKind.person => {
      'last_name': lastName.trim(),
      'first_name': firstName.trim(),
      if (birthDate != null) 'birth_date': Formatters.isoDate(birthDate!),
    },
  };

  PartyAddress? address(String country) => hasAddress
      ? PartyAddress(
          line1: addressLine1.trim(),
          line2: addressLine2.trim(),
          postalCode: postalCode.trim(),
          city: city.trim(),
          country: country,
        )
      : null;
}

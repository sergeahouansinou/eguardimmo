import 'tenant_input.dart';
import 'tenant_party.dart';

enum TenantLanguage(final String key, final String label) {
  french('fr', 'Français'),
  english('en', 'English'),
  dutch('nl', 'Nederlands'),
  german('de', 'Deutsch');

  static TenantLanguage of(String key) => values.firstWhere(
    (language) => language.key == key,
    orElse: () => french,
  );
}

enum TenantField() {
  name,
  siren,
  birth,
  contact,
  email,
  phone,
  address,
  invite,
  duplicate,
}

/// Instantané des saisies du formulaire : sert à valider, à construire la
/// requête et à restaurer l'état d'avant un remplissage rapide.
class const TenantFormValues({
  final PartyKind kind = PartyKind.person,
  final TenantLanguage language = TenantLanguage.french,
  final String firstName = '',
  final String lastName = '',
  final String companyName = '',
  final String siren = '',
  final String birth = '',
  final String profession = '',
  final String email = '',
  final String phone = '',
  final String line1 = '',
  final String postalCode = '',
  final String city = '',
  final IdentifierScheme scheme = IdentifierScheme.nationalId,
  final String idNumber = '',
}) {
  factory TenantFormValues.contact({
    required String name,
    String? email,
    String? phone,
  }) {
    final words = name.trim().split(RegExp(r'\s+'));
    return TenantFormValues(
      firstName: words.length > 1 ? words.first : '',
      lastName: words.length > 1 ? words.skip(1).join(' ') : words.first,
      email: email ?? '',
      phone: phone ?? '',
    );
  }

  factory TenantFormValues.from(TenantProfile profile) {
    final birth = profile.birthDate;
    final identifier = profile.identifiers
        .where(
          (entry) =>
              IdentifierScheme.forKind(profile.kind).contains(entry.scheme),
        )
        .firstOrNull;
    return TenantFormValues(
      kind: profile.kind,
      language: TenantLanguage.of(profile.language),
      firstName: profile.firstName ?? '',
      lastName: profile.lastName ?? '',
      companyName: profile.companyName ?? '',
      birth: birth == null ? '' : formatBirth(birth),
      profession: profile.profession ?? '',
      email: profile.primary(ContactType.email)?.value ?? '',
      phone: profile.primary(ContactType.phone)?.value ?? '',
      line1: profile.address?.line1 ?? '',
      postalCode: profile.address?.postalCode ?? '',
      city: profile.address?.city ?? '',
      scheme: profile.kind == PartyKind.person
          ? identifier?.scheme ?? IdentifierScheme.nationalId
          : IdentifierScheme.siren,
      siren: profile.kind == PartyKind.company ? identifier?.value ?? '' : '',
    );
  }

  static String formatBirth(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  static DateTime? parseBirth(String text) {
    final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(text.trim());
    if (match == null) return null;
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    final date = DateTime(year, month, day);
    return date.year == year && date.month == month && date.day == day
        ? date
        : null;
  }

  bool get isCompany => kind == PartyKind.company;

  String get displayName => isCompany
      ? companyName.trim()
      : [
          firstName.trim(),
          lastName.trim(),
        ].where((p) => p.isNotEmpty).join(' ');

  String get sirenDigits => siren.replaceAll(RegExp(r'\s'), '');

  bool get hasAddress =>
      line1.trim().isNotEmpty ||
      postalCode.trim().isNotEmpty ||
      city.trim().isNotEmpty;

  TenantFormValues copyWith({
    PartyKind? kind,
    TenantLanguage? language,
    String? firstName,
    String? lastName,
    String? companyName,
    String? siren,
    String? birth,
    String? profession,
    String? email,
    String? phone,
    String? line1,
    String? postalCode,
    String? city,
    IdentifierScheme? scheme,
    String? idNumber,
  }) => TenantFormValues(
    kind: kind ?? this.kind,
    language: language ?? this.language,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    companyName: companyName ?? this.companyName,
    siren: siren ?? this.siren,
    birth: birth ?? this.birth,
    profession: profession ?? this.profession,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    line1: line1 ?? this.line1,
    postalCode: postalCode ?? this.postalCode,
    city: city ?? this.city,
    scheme: scheme ?? this.scheme,
    idNumber: idNumber ?? this.idNumber,
  );

  TenantInput toInput(String note) => TenantInput(
    kind: kind,
    lastName: lastName,
    firstName: firstName,
    companyName: companyName,
    birthDate: isCompany ? null : parseBirth(birth),
    email: email,
    phone: phone,
    profession: profession,
    note: note,
    addressLine1: line1,
    postalCode: postalCode,
    city: city,
    idScheme: isCompany
        ? (sirenDigits.isEmpty ? null : IdentifierScheme.siren)
        : (idNumber.trim().isEmpty ? null : scheme),
    idNumber: isCompany ? sirenDigits : idNumber,
    language: language.key,
  );
}

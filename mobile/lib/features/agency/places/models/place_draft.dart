import '../../properties/models/country_catalog.dart';
import '../../properties/models/property.dart';
import '../../properties/models/property_address.dart';

class const PlaceDraft({
  final String name = '',
  final PropertyType type = PropertyType.building,
  final String line1 = '',
  final String line2 = '',
  final String postalCode = '',
  final String city = '',
  final String country = CountryCatalog.defaultCode,
}) {
  factory PlaceDraft.fromDetail(PropertyDetail detail) => PlaceDraft(
    name: detail.name,
    type: detail.type,
    line1: detail.address.line1,
    line2: detail.address.line2 ?? '',
    postalCode: detail.address.postalCode,
    city: detail.address.city,
    country: detail.address.country,
  );

  PropertyAddress get address => PropertyAddress(
    line1: line1,
    line2: line2,
    postalCode: postalCode,
    city: city,
    country: country,
  );

  bool get postalRequired => !CountryCatalog.postalCodeOptional(country);

  Map<String, String> get problems => {
    if (name.trim().isEmpty) 'name': 'Ce champ est requis',
    if (line1.trim().isEmpty) 'address.line1': 'Ce champ est requis',
    if (postalRequired && postalCode.trim().isEmpty)
      'address.postal_code': 'Ce champ est requis',
    if (city.trim().isEmpty) 'address.city': 'Ce champ est requis',
  };

  int get missingCount => problems.length;

  PlaceDraft copyWith({
    String? name,
    PropertyType? type,
    String? line1,
    String? line2,
    String? postalCode,
    String? city,
    String? country,
  }) => PlaceDraft(
    name: name ?? this.name,
    type: type ?? this.type,
    line1: line1 ?? this.line1,
    line2: line2 ?? this.line2,
    postalCode: postalCode ?? this.postalCode,
    city: city ?? this.city,
    country: country ?? this.country,
  );
}

class const PlaceFormArgs({
  final String? placeId,
  final String? defaultCountry,
}) {}

class const PlaceAddressArgs(
  final PlaceDraft draft, {
  final bool fromMap = false,
}) {}

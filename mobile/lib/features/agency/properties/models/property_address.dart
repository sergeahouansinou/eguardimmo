import '../../../../core/utils/json_reader.dart';
import 'country_catalog.dart';

class const PropertyAddress({
  required final String line1,
  final String? line2,
  required final String postalCode,
  required final String city,
  required final String country,
}) {
  factory PropertyAddress.fromJson(Map<String, Object?> json) =>
      PropertyAddress(
        line1: Json.string(json, 'line1'),
        line2: Json.stringOrNull(json, 'line2'),
        postalCode: Json.stringOrNull(json, 'postal_code') ?? '',
        city: Json.string(json, 'city'),
        country: Json.string(json, 'country'),
      );

  Map<String, Object?> toJson() => {
    'line1': line1.trim(),
    'line2': _blankToNull(line2),
    'postal_code': _blankToNull(postalCode),
    'city': city.trim(),
    'country': country,
  };

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  String get cityLine => '$postalCode $city'.trim();

  String get oneLine => [
    line1,
    ?line2,
    cityLine,
  ].where((part) => part.trim().isNotEmpty).join(', ');

  String get countryName => CountryCatalog.nameOf(country);
}

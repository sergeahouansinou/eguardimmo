import '../../../../../core/utils/json_reader.dart';

class const CityOption({
  required final String id,
  required final String name,
  required final String country,
  final String? postalCode,
}) {
  factory CityOption.fromJson(Map<String, Object?> json) => CityOption(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
    postalCode: Json.stringOrNull(json, 'postal_code'),
    country: Json.string(json, 'country'),
  );

  String get label => postalCode == null ? name : '$name ($postalCode)';
}

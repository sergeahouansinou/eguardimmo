import '../../properties/models/property_address.dart';

abstract final class PlaceMapLink() {
  static Uri uri(PropertyAddress address) => Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': '${address.oneLine}, ${address.countryName}'},
  );
}

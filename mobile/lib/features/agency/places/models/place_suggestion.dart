import '../../../../core/display/list_display_options.dart';
import '../../properties/models/property.dart';

class const PlaceSuggestion({
  required final String city,
  required final String postalCode,
  required final String country,
}) {
  static const minQueryLength = 2;
  static const limit = 7;

  static List<PlaceSuggestion> search(
    List<PropertySummary> places,
    String query,
  ) {
    final term = ListDisplaySpec.fold(query.trim());
    if (term.length < minQueryLength) return const [];
    final seen = <String>{};
    final found = <PlaceSuggestion>[];
    for (final place in places) {
      final address = place.address;
      final matches =
          ListDisplaySpec.fold(address.city).contains(term) ||
          address.postalCode.startsWith(term);
      if (!matches) continue;
      final key = '${address.country}|${address.postalCode}|${address.city}';
      if (seen.add(key)) {
        found.add(
          PlaceSuggestion(
            city: address.city,
            postalCode: address.postalCode,
            country: address.country,
          ),
        );
      }
      if (found.length == limit) break;
    }
    return found;
  }
}

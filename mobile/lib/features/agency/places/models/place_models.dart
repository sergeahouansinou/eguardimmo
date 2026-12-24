import '../../../../core/display/list_display_options.dart';
import '../../properties/models/country_catalog.dart';
import '../../properties/models/property.dart';
import '../../properties/models/property_address.dart';

extension PlaceTypeLabel on PropertyType {
  String get siteLabel => switch (this) {
    PropertyType.building => 'Immeuble',
    PropertyType.house => 'Maison',
    PropertyType.complex => 'Ensemble',
  };
}

String unitsCountText(int count) =>
    count > 1 ? '$count unités' : '$count unité';

String countryLabel(String code) => '${CountryCatalog.nameOf(code)} ($code)';

enum PlaceStatusFilter(final String label) {
  active('Actifs'),
  archived('Archivés'),
  all('Tous'),
}

class const PlacesFilter({
  final String query = '',
  final PropertyType? type,
  final PlaceStatusFilter status = PlaceStatusFilter.active,
  final String? city,
}) {
  PlacesFilter copyWith({
    String? query,
    PropertyType? type,
    bool clearType = false,
    PlaceStatusFilter? status,
    String? city,
    bool clearCity = false,
  }) => PlacesFilter(
    query: query ?? this.query,
    type: clearType ? null : type ?? this.type,
    status: status ?? this.status,
    city: clearCity ? null : city ?? this.city,
  );

  bool get isDefault => status == PlaceStatusFilter.active && city == null;

  bool matches(PropertySummary place) {
    final statusOk = switch (status) {
      PlaceStatusFilter.all => true,
      PlaceStatusFilter.archived => place.isArchived,
      PlaceStatusFilter.active => !place.isArchived,
    };
    final term = ListDisplaySpec.fold(query.trim());
    final address = place.address;
    final queryOk =
        term.isEmpty ||
        ListDisplaySpec.fold(
          '${place.name} ${address.line1} ${address.city} ${address.postalCode}',
        ).contains(term);
    return statusOk &&
        (type == null || place.type == type) &&
        (city == null || address.city == city) &&
        queryOk;
  }

  List<PropertySummary> apply(List<PropertySummary> places) => [
    for (final place in places)
      if (matches(place)) place,
  ];
}

List<String> citiesOf(List<PropertySummary> places) {
  final cities = {for (final place in places) place.address.city}.toList()
    ..sort(
      (a, b) => ListDisplaySpec.fold(a).compareTo(ListDisplaySpec.fold(b)),
    );
  return cities;
}

String addressLine(PropertyAddress address) => address.oneLine;

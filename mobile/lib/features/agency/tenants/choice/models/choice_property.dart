import '../../../properties/models/property.dart';

/// Un bien proposé pour rattacher un bail : titre, ville, type et unités.
class const ChoiceProperty({
  required final String id,
  required final String title,
  required final String city,
  required final String kind,
  required final int units,
  required final int free,
}) {
  factory ChoiceProperty.of(PropertySummary property, int units, int free) =>
      ChoiceProperty(
        id: property.id,
        title: property.name,
        city: property.address.city,
        kind: switch (property.type) {
          PropertyType.building => 'Immeuble',
          PropertyType.house => 'Maison',
          PropertyType.complex => 'Ensemble',
        },
        units: units,
        free: free,
      );

  bool get isFull => free == 0;

  String get unitsLabel => '$units ${units > 1 ? 'unités' : 'unité'}';

  String get freeLabel =>
      isFull ? 'Complet' : '$free ${free > 1 ? 'libres' : 'libre'}';

  String get hint => '$title · $city';

  bool matches(String query) {
    final needle = query.trim().toLowerCase();
    return needle.isEmpty || '$title $city'.toLowerCase().contains(needle);
  }
}

class const ChoiceData({
  required final List<ChoiceProperty> properties,
  final bool truncated = false,
}) {}

enum ChoiceFilter(final String label) {
  all('Tous'),
  withFree('Avec unité libre'),
  full('Complets');

  bool accepts(ChoiceProperty property) => switch (this) {
    all => true,
    withFree => !property.isFull,
    full => property.isFull,
  };
}

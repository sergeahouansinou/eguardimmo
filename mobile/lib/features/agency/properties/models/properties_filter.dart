import '../../../../core/display/list_display_options.dart';
import '../display/property_display_specs.dart';
import 'property.dart';

enum PropertyStatusFilter(final String label) {
  all('Tous'),
  active('Actifs'),
  archived('Archivés'),
}

class const PropertiesFilter({
  final String query = '',
  final PropertyStatusFilter status = PropertyStatusFilter.all,
  final PropertyType? type,
}) {
  PropertiesFilter copyWith({
    String? query,
    PropertyStatusFilter? status,
    PropertyType? type,
    bool clearType = false,
  }) => PropertiesFilter(
    query: query ?? this.query,
    status: status ?? this.status,
    type: clearType ? null : type ?? this.type,
  );

  bool get isDefault => status == PropertyStatusFilter.all && type == null;

  bool get hasFilter => type != null;

  String get summary => [
    if (type case final type?) type.label,
    if (status != PropertyStatusFilter.all) status.label,
  ].join(' · ');

  bool matches(PropertyRow row) {
    final property = row.property;
    final statusOk = switch (status) {
      PropertyStatusFilter.all => true,
      PropertyStatusFilter.active => !property.isArchived,
      PropertyStatusFilter.archived => property.isArchived,
    };
    final typeOk = type == null || property.type == type;
    final term = ListDisplaySpec.fold(query.trim());
    final queryOk =
        term.isEmpty ||
        ListDisplaySpec.fold(
          '${property.name} ${property.address.line1} ${property.address.city} ${property.address.postalCode}',
        ).contains(term);
    return statusOk && typeOk && queryOk;
  }

  List<PropertyRow> apply(Iterable<PropertyRow> rows) => [
    for (final row in rows)
      if (matches(row)) row,
  ];

  int count(Iterable<PropertyRow> rows, PropertyStatusFilter status) =>
      copyWith(status: status, query: '').apply(rows).length;
}

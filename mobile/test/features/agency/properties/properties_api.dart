import 'dart:convert';
import 'dart:typed_data';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';

const propertyRoy = '01a1ef81-4fa7-73e7-83f2-ee41e69f4bee';
const propertyVilla = '01a1ef81-4fa7-73e7-83f2-ee41e69f4bef';
const propertyArchived = '01a1ef81-4fa7-73e7-83f2-ee41e69f4bf0';
const unitA1 = '01a1ef81-4fa8-7000-8000-000000000001';
const unitA2 = '01a1ef81-4fa8-7000-8000-000000000002';
const unitP1 = '01a1ef81-4fa8-7000-8000-000000000003';
const unitV1 = '01a1ef81-4fa8-7000-8000-000000000004';
const unitA0 = '01a1ef81-4fa8-7000-8000-000000000005';
const photo1 = '01a1ef81-4fa9-7000-8000-000000000001';
const photo2 = '01a1ef81-4fa9-7000-8000-000000000002';
const partyAwa = '01a1ef81-4faa-7000-8000-000000000001';
const leaseA1 = '01a1ef81-4fb2-7000-8000-000000000001';

Object? propertiesFixture(String name) => apiFixture('agency/properties/$name');

/// Serveur simulé du domaine biens/lots : lectures depuis les fixtures,
/// écritures répondant comme les vraies Resources. `script` impose la réponse
/// suivante d'une route (`METHODE /chemin` relatif à l'organisation).
final Uint8List _pixel = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  ),
);

class PropertiesApi() {
  String roles = 'agency/roles_manager';
  final Map<String, List<Object?>> script = {};

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    if (call.method == 'DOWNLOAD') return _pixel;
    final rest = call.path.substring(prefix.length);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return switch (call.method) {
      'GET' => _read(rest, call.query ?? const {}) ?? agencyApi(call),
      'DELETE' when rest.endsWith('/archive') => _written(rest),
      'DELETE' => const <String, Object?>{},
      _ => _written(rest),
    };
  }

  Object? _read(String rest, Map<String, Object?> query) {
    final route = rest.split('/').where((s) => s.isNotEmpty).toList();
    return switch (route) {
      [] => apiFixture('agency/visits/organization'),
      ['roles'] => apiFixture(roles),
      ['listings'] => propertiesFixture(
        query['unit_id'] == unitA1
            ? 'listings_for_unit'
            : 'listings_for_unit_empty',
      ),
      ['listings', 'cities'] => apiFixture('agency/visits/cities'),
      ['listings', _] => propertiesFixture('listing_unit_linked'),
      ['properties'] => propertiesFixture('properties'),
      ['properties', final id] => _property(id),
      ['properties', _, 'contacts'] => propertiesFixture('property_contacts'),
      ['units'] => _units(query),
      ['units', final id] => _unit(id),
      ['units', final id, 'annexes'] => propertiesFixture(
        id == unitA1 ? 'unit_tree_a1' : 'unit_tree_a2',
      ),
      ['units', final id, 'photos'] => propertiesFixture(
        id == unitA1 ? 'photos_a1' : 'photos_empty',
      ),
      ['units', final id, 'ownerships'] => propertiesFixture(
        id == unitA1 ? 'ownerships_a1' : 'ownerships_empty',
      ),
      ['parties', partyAwa] => propertiesFixture('party_awa'),
      ['leases', 'occupancy'] => _occupancy(query),
      ['catalog', 'vocabularies', 'unit_type', 'terms'] => propertiesFixture(
        'terms_unit_type',
      ),
      ['catalog', 'vocabularies', 'contact_category', 'terms'] =>
        propertiesFixture('terms_contact_category'),
      ['catalog', 'custom-fields', 'property'] => propertiesFixture(
        'custom_fields_property',
      ),
      ['catalog', 'custom-fields', 'unit'] => propertiesFixture(
        'custom_fields_unit',
      ),
      ['catalog', 'tags'] => propertiesFixture('tags'),
      _ => null,
    };
  }

  Object? _property(String id) => switch (id) {
    propertyRoy => propertiesFixture('property_roy'),
    propertyVilla => propertiesFixture('property_villa'),
    propertyArchived => propertiesFixture('property_archived'),
    _ => null,
  };

  Object? _unit(String id) => switch (id) {
    unitA1 => propertiesFixture('unit_a1'),
    unitA2 => propertiesFixture('unit_a2'),
    unitP1 => propertiesFixture('unit_p1'),
    unitA0 => propertiesFixture('unit_a0'),
    _ => null,
  };

  Object? _units(Map<String, Object?> query) => switch (query['property']) {
    propertyRoy => propertiesFixture('units_roy'),
    propertyVilla || propertyArchived => propertiesFixture('units_empty'),
    _ => propertiesFixture('units'),
  };

  Object? _occupancy(Map<String, Object?> query) {
    final asked = {...?(query['units[]'] as List<Object?>?)};
    final all = propertiesFixture('occupancy')! as Map<String, Object?>;
    return {
      'data': [
        for (final entry in all['data']! as List<Object?>)
          if (asked.contains(
            ((entry! as Map<String, Object?>)['unit']!
                as Map<String, Object?>)['id'],
          ))
            entry,
      ],
    };
  }

  Object? _written(String rest) {
    final route = rest.split('/').where((s) => s.isNotEmpty).toList();
    return switch (route) {
      ['listings'] => propertiesFixture('listing_unit_linked'),
      ['listings', _, 'photos'] => propertiesFixture('listing_photo_created'),
      ['listings', _] => propertiesFixture('listing_unit_linked'),
      ['properties'] => propertiesFixture('property_villa'),
      ['properties', _, 'contacts', ...] => propertiesFixture(
        'property_contact_created',
      ),
      ['properties', final id, ...] when _property(id) != null => _property(id),
      ['units'] => propertiesFixture('unit_a2'),
      ['units', _, 'photos', ...] => propertiesFixture('photo_created'),
      ['units', _, 'ownerships', ...] => propertiesFixture('ownership_created'),
      ['units', final id, ...] when _unit(id) != null => _unit(id),
      _ => const <String, Object?>{},
    };
  }
}

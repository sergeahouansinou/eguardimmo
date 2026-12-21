import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../models/portfolio.dart';
import '../models/planning_member.dart';
import '../models/planning_parts.dart';

/// Listes de référence des formulaires et des fiches : membres de l'équipe,
/// contacts, biens et lots. Lecture seule.
class const PlanningLookupService(final ApiClient _api) {
  static const contactLimit = 25;

  Future<List<PlanningMember>> members(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_org(organization)}/members'),
      'membres',
    ))
      PlanningMember.fromJson(Json.object(entry, 'membre')),
  ];

  Future<List<PlanningContact>> contacts(
    String organization, {
    String query = '',
  }) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/parties',
        query: {
          'per_page': contactLimit,
          if (query.trim().isNotEmpty) 'q': query.trim(),
        },
      ),
      'contacts',
    ))
      PlanningContact.fromJson(Json.object(entry, 'contact')),
  ];

  Future<List<NamedRef>> properties(String organization) =>
      _all(organization, '/properties', NamedRef.fromJson);

  Future<List<PlanningUnit>> units(String organization, String propertyId) =>
      _all(
        organization,
        '/units',
        PlanningUnit.fromJson,
        filters: {'property': PathIds.uuid(propertyId)},
      );

  Future<PlanningContact> contact(String organization, String id) async =>
      PlanningContact.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/parties/${PathIds.uuid(id)}'),
          'contact',
        ),
      );

  Future<AgencyProperty> property(String organization, String id) async =>
      AgencyProperty.fromJson(
        Json.data(
          await _api.get(
            '${_org(organization)}/properties/${PathIds.uuid(id)}',
          ),
          'bien',
        ),
      );

  Future<AgencyLease> lease(String organization, String id) async =>
      AgencyLease.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/leases/${PathIds.uuid(id)}'),
          'bail',
        ),
      );

  Future<PlanningUnit> unit(String organization, String id) async =>
      PlanningUnit.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/units/${PathIds.uuid(id)}'),
          'lot',
        ),
      );

  Future<List<T>> _all<T>(
    String organization,
    String path,
    T Function(Map<String, Object?> entry) read, {
    Map<String, Object?> filters = const {},
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}$path',
        query: {
          ...filters,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      path,
      read,
    ),
  );

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}

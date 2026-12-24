import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../planning/models/planning_member.dart';
import '../../shared/lookup_models.dart';

/// Listes de référence du formulaire de tâche : biens, lots d'un bien et
/// membres de l'équipe. Lecture seule, listes lues en entier.
class const HousekeepingLookupService(final ApiClient _api) {
  Future<List<PropertyOption>> properties(String organization) =>
      _all(organization, '/properties', PropertyOption.fromJson, const {});

  Future<List<UnitOption>> units(String organization, String propertyId) =>
      _all(organization, '/units', UnitOption.fromJson, {
        'property': PathIds.uuid(propertyId),
      });

  Future<List<PlanningMember>> members(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_org(organization)}/members'),
      'membres',
    ))
      PlanningMember.fromJson(Json.object(entry, 'membre')),
  ];

  Future<List<T>> _all<T>(
    String organization,
    String path,
    T Function(Map<String, Object?> entry) read,
    Map<String, Object?> filters,
  ) => CursorPages.collect(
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

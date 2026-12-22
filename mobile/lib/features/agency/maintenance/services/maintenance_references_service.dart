import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/form_references.dart';
import '../models/maintenance_new.dart';

/// Listes complètes des sélecteurs du formulaire « Ajouter à la maintenance » :
/// lots et propriétés.
class const MaintenanceReferencesService(final ApiClient _api) {
  Future<List<UnitOption>> units(String organization) =>
      _all(organization, '/units', UnitOption.fromJson);

  Future<List<PropertyOption>> properties(String organization) =>
      _all(organization, '/properties', PropertyOption.fromJson);

  Future<List<T>> _all<T>(
    String organization,
    String path,
    T Function(Map<String, Object?> entry) read,
  ) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '/org/${PathIds.segment(organization)}$path',
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      path,
      read,
    ),
  );
}

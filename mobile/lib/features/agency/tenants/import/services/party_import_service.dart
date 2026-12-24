import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/import_row.dart';

/// Import en une fois de fiches locataires (`POST /parties/import`) : tout ou
/// rien, rejouable avec le même `client_id`.
class PartyImportService(final ApiClient _api) {
  String? _country;

  /// Nombre de fiches créées.
  Future<int> importRows(
    String organization, {
    required String clientId,
    required bool allowDuplicates,
    required List<ImportRow> rows,
  }) async {
    final country = await _organizationCountry(organization);
    final body = Json.data(
      await _api.post(
        '${_base(organization)}/parties/import',
        body: {
          'client_id': clientId,
          'allow_duplicates': allowDuplicates,
          'rows': [for (final row in rows) row.toJson(country)],
        },
      ),
      'import',
    );
    return Json.integer(body, 'count');
  }

  Future<String> _organizationCountry(String organization) async {
    final cached = _country;
    if (cached != null) return cached;
    final data = Json.data(await _api.get(_base(organization)), 'agence');
    return _country = Json.string(data, 'country');
  }

  String _base(String organization) => '/org/${PathIds.segment(organization)}';
}

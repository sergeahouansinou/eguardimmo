import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import 'lookup_models.dart';

/// Recherches de référence (contacts, lots, biens) pour les sélecteurs des
/// formulaires. Le serveur filtre : seule la première page de résultats est
/// lue, la personne affine sa recherche.
class const LookupService(final ApiClient _api) {
  static const pageSize = 25;

  Future<List<PartyOption>> parties(String organization, {String q = ''}) =>
      _list(
        organization,
        '/parties',
        PartyOption.fromJson,
        query: {'q': ?_term(q), 'status': 'active'},
      );

  Future<List<UnitOption>> units(
    String organization, {
    String q = '',
    String? propertyId,
    bool rootOnly = false,
  }) => _list(
    organization,
    '/units',
    UnitOption.fromJson,
    query: {
      'q': ?_term(q),
      'property': ?(propertyId == null ? null : PathIds.uuid(propertyId)),
      if (rootOnly) 'root': 1,
    },
  );

  Future<List<PropertyOption>> properties(
    String organization, {
    String q = '',
  }) => _list(
    organization,
    '/properties',
    PropertyOption.fromJson,
    query: {'q': ?_term(q)},
  );

  /// Contact minimal (prospect, locataire) : le serveur signale les doublons.
  Future<PartyOption> createParty(
    String organization, {
    required String firstName,
    required String lastName,
    String? email,
    String? phone,
  }) async => PartyOption.fromJson(
    Json.data(
      await _api.post(
        '/org/${PathIds.segment(organization)}/parties',
        body: {
          'kind': 'person',
          'first_name': firstName,
          'last_name': lastName,
          'contact_points': [
            if (email != null && email.isNotEmpty)
              {'type': 'email', 'value': email, 'primary': true},
            if (phone != null && phone.isNotEmpty)
              {'type': 'phone', 'value': phone, 'primary': true},
          ],
        },
      ),
      'contact',
    ),
  );

  static String? _term(String q) => q.trim().isEmpty ? null : q.trim();

  Future<List<T>> _list<T>(
    String organization,
    String path,
    T Function(Map<String, Object?> entry) read, {
    required Map<String, Object?> query,
  }) async {
    final body = await _api.get(
      '/org/${PathIds.segment(organization)}$path',
      query: {...query, 'per_page': pageSize},
    );
    return [
      for (final entry in Json.dataList(body, path))
        read(Json.object(entry, path)),
    ];
  }
}

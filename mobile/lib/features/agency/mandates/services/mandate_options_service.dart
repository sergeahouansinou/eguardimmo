import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/mandate_options.dart';

/// Choix proposés à la création d'un mandat : mandants (contacts), lots et
/// types de mandat. La recherche est faite par le serveur.
class const MandateOptionsService(final ApiClient _api) {
  static const searchLimit = 25;

  Future<List<PartyOption>> parties(String organization, String query) async =>
      [
        for (final json in await _search(organization, 'parties', query))
          if (json['archived_at'] == null && json['is_anonymized'] == false)
            PartyOption.fromJson(json),
      ];

  Future<List<UnitOption>> units(String organization, String query) async => [
    for (final json in await _search(organization, 'units', query))
      if (json['archived_at'] == null) UnitOption.fromJson(json),
  ];

  Future<List<MandateTypeOption>> mandateTypes(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/catalog/vocabularies/mandate_type/terms',
      ),
      'types de mandat',
    ))
      if (Json.object(entry, 'type')['archived'] != true)
        MandateTypeOption.fromJson(Json.object(entry, 'type')),
  ];

  Future<List<Map<String, Object?>>> _search(
    String organization,
    String resource,
    String query,
  ) async {
    final page = CursorPages.parse(
      await _api.get(
        '${_org(organization)}/$resource',
        query: {
          'status': 'active',
          'per_page': searchLimit,
          if (query.trim().isNotEmpty) 'q': query.trim(),
        },
      ),
      resource,
      (entry) => entry,
    );
    return page.items;
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}

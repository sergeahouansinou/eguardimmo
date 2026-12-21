import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/document_kinds.dart';
import '../models/subject_option.dart';

/// Recherche des objets auxquels rattacher un document : lots, baux,
/// locataires et tiers, mandats. Lecture seule des listes de l'organisation,
/// première page seulement : `hasMore` invite à préciser la recherche.
class const SubjectSearchService(final ApiClient _api) {
  static const pageSize = 25;

  static const searchable = [
    SubjectType.unit,
    SubjectType.party,
    SubjectType.lease,
    SubjectType.mandate,
  ];

  Future<SubjectResults> search(
    String organization,
    SubjectType type,
    String query,
  ) async {
    final path = switch (type) {
      SubjectType.unit => 'units',
      SubjectType.party => 'parties',
      SubjectType.lease => 'leases',
      SubjectType.mandate => 'mandates',
      _ => throw ArgumentError('Aucune recherche pour ${type.key}'),
    };
    final term = query.trim();
    final body = Json.object(
      await _api.get(
        '/org/${PathIds.segment(organization)}/$path',
        query: {'per_page': pageSize, if (term.isNotEmpty) 'q': term},
      ),
      path,
    );
    return SubjectResults(
      options: [
        for (final entry in Json.dataList(body, path))
          _option(type, Json.object(entry, path)),
      ],
      hasMore:
          Json.stringOrNull(Json.child(body, 'meta'), 'next_cursor') != null,
    );
  }

  SubjectOption _option(SubjectType type, Map<String, Object?> json) {
    final id = Json.string(json, 'id');
    return switch (type) {
      SubjectType.unit => SubjectOption(
        type: type,
        id: id,
        label:
            '${Json.string(Json.child(json, 'property'), 'name')} · ${Json.string(json, 'reference')}',
        detail: Json.stringOrNull(Json.child(json, 'unit_type'), 'label'),
      ),
      SubjectType.party => SubjectOption(
        type: type,
        id: id,
        label: Json.string(json, 'display_name'),
        detail: Json.stringOrNull(json, 'primary_email'),
      ),
      SubjectType.lease => SubjectOption(
        type: type,
        id: id,
        label: Json.string(json, 'reference'),
        detail: [
          for (final tenant in Json.list(json['tenants'], 'tenants'))
            Json.string(Json.object(tenant, 'locataire'), 'display_name'),
        ].join(', '),
      ),
      _ => SubjectOption(
        type: type,
        id: id,
        label: Json.string(json, 'reference'),
        detail: Json.stringOrNull(Json.child(json, 'mandant'), 'display_name'),
      ),
    };
  }
}

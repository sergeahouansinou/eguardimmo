import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/emergency_draft.dart';
import '../models/form_references.dart';

/// Référentiels des formulaires d'intervention : lots, natures, contexte du
/// lot (mandat, plafond, locataires) et noms des prestataires.
class const MaintenanceCatalogService(final ApiClient _api) {
  static const unitsPageSize = 25;

  Future<CursorPage<UnitOption>> units(
    String organization, {
    String? search,
    String? cursor,
  }) async => CursorPages.parse(
    await _api.get(
      '${_org(organization)}/units',
      query: {
        if (search != null && search.length >= 2) 'q': search,
        'per_page': unitsPageSize,
        'cursor': ?cursor,
      },
    ),
    'lots',
    UnitOption.fromJson,
  );

  Future<List<NatureTerm>> natures(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/catalog/vocabularies/intervention_nature/terms',
      ),
      'natures',
    ))
      NatureTerm.fromJson(Json.object(entry, 'nature')),
  ];

  Future<InterventionContext> context(
    String organization,
    String unitId,
  ) async => InterventionContext.fromJson(
    Json.data(
      await _api.get(
        '${_org(organization)}/interventions/context',
        query: {'unit_id': PathIds.uuid(unitId)},
      ),
      'contexte',
    ),
  );

  Future<String> currency(String organization) async => Json.string(
    Json.data(await _api.get(_org(organization)), 'organisation'),
    'currency',
  );

  Future<Map<String, String>> supplierNames(String organization) async {
    final suppliers = await CursorPages.collect(
      (cursor) async => CursorPages.parse(
        await _api.get(
          '${_org(organization)}/suppliers',
          query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
        ),
        'prestataires',
        (json) => MapEntry(
          Json.string(Json.child(json, 'party'), 'id'),
          Json.stringOrNull(Json.child(json, 'party'), 'name') ??
              'Prestataire sans nom',
        ),
      ),
    );
    return Map.fromEntries(suppliers);
  }

  Future<List<EmergencySupplier>> activeSuppliers(String organization) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_org(organization)}/suppliers',
            query: {
              'status': 'active',
              'per_page': CursorPages.pageSize,
              'cursor': ?cursor,
            },
          ),
          'prestataires',
          (json) => EmergencySupplier(
            partyId: Json.string(Json.child(json, 'party'), 'id'),
            name:
                Json.stringOrNull(Json.child(json, 'party'), 'name') ??
                'Prestataire sans nom',
          ),
        ),
      );

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}

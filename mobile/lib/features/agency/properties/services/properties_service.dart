import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/drafts.dart';
import '../models/property.dart';
import '../models/property_contact.dart';
import 'paged_reader.dart';

class const PropertiesService(final ApiClient _api) {
  Future<Listing<PropertySummary>> properties(
    String organization, {
    String status = 'all',
  }) => PagedReader.readAll(
    (cursor) => _api.get(
      '${_org(organization)}/properties',
      query: {
        'status': status,
        'per_page': PagedReader.pageSize,
        'cursor': ?cursor,
      },
    ),
    'biens',
    PropertySummary.fromJson,
  );

  Future<PropertyDetail> property(String organization, String id) async =>
      PropertyDetail.fromJson(
        Json.data(await _api.get(_path(organization, id)), 'bien'),
      );

  Future<PropertyDetail> create(
    String organization,
    PropertyDraft draft,
  ) async => PropertyDetail.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/properties',
        body: draft.createBody(),
      ),
      'bien',
    ),
  );

  Future<PropertyDetail> update(
    String organization,
    String id,
    PropertyDraft draft, {
    required int lockVersion,
  }) async => PropertyDetail.fromJson(
    Json.data(
      await _api.patch(
        _path(organization, id),
        body: draft.updateBody(lockVersion),
      ),
      'bien',
    ),
  );

  Future<PropertyDetail> archive(String organization, String id) async =>
      PropertyDetail.fromJson(
        Json.data(
          await _api.post('${_path(organization, id)}/archive'),
          'bien',
        ),
      );

  Future<PropertyDetail> restore(String organization, String id) async =>
      PropertyDetail.fromJson(
        Json.data(
          await _api.delete('${_path(organization, id)}/archive'),
          'bien',
        ),
      );

  Future<List<PropertyContact>> contacts(
    String organization,
    String propertyId,
  ) async => (await PagedReader.readAll(
    (cursor) => _api.get(
      '${_path(organization, propertyId)}/contacts',
      query: {'per_page': PagedReader.pageSize, 'cursor': ?cursor},
    ),
    'contacts du bien',
    PropertyContact.fromJson,
  )).items;

  Future<PropertyContact> addContact(
    String organization,
    String propertyId, {
    required String partyId,
    String? unitId,
    String? categoryId,
  }) async => PropertyContact.fromJson(
    Json.data(
      await _api.post(
        '${_path(organization, propertyId)}/contacts',
        body: {
          'party_id': PathIds.uuid(partyId),
          'unit_id': unitId == null ? null : PathIds.uuid(unitId),
          'contact_category_id': categoryId == null
              ? null
              : PathIds.uuid(categoryId),
        },
      ),
      'contact du bien',
    ),
  );

  Future<void> removeContact(
    String organization,
    String propertyId,
    String linkId,
  ) async {
    await _api.delete(
      '${_path(organization, propertyId)}/contacts/${PathIds.uuid(linkId)}',
    );
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';

  String _path(String organization, String id) =>
      '${_org(organization)}/properties/${PathIds.uuid(id)}';
}

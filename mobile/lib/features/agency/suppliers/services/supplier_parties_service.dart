import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/supplier_party.dart';

/// Annuaire des contacts (module Parties) : identité d'un prestataire et
/// recherche d'une partie existante.
class const SupplierPartiesService(final ApiClient _api) {
  static const minQueryLength = 2;
  static const searchPageSize = 20;

  Future<SupplierContact> party(String organization, String partyId) async =>
      SupplierContact.fromJson(
        Json.data(
          await _api.get(
            '${_org(organization)}/parties/${PathIds.uuid(partyId)}',
          ),
          'contact',
        ),
      );

  Future<CursorPage<PartyHit>> search(
    String organization,
    String query, {
    String? cursor,
  }) async => CursorPages.parse(
    await _api.get(
      '${_org(organization)}/parties',
      query: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        'per_page': searchPageSize,
        'cursor': ?cursor,
      },
    ),
    'contacts',
    PartyHit.fromJson,
  );

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}

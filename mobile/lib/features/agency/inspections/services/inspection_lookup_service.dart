import 'dart:async';

import '../../../../core/models/address.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/inspection_catalog.dart';
import '../models/inspection_lease.dart';

/// Listes de référence des états des lieux : baux à inspecter (avec l'adresse
/// du bien) et catalogues de zones et de types d'éléments.
class const InspectionLookupService(final ApiClient _api) {
  Future<List<InspectionLease>> leases(String organization) async {
    final List<InspectionLease> leases;
    final List<(String, Address)> addresses;
    try {
      (leases, addresses) = await (
        _all(organization, '/leases', InspectionLease.fromJson),
        _all(organization, '/properties', _propertyAddress),
      ).wait;
    } on ParallelWaitError<
      (List<InspectionLease>?, List<(String, Address)>?),
      (AsyncError?, AsyncError?)
    > catch (error) {
      final cause = error.errors.$1 ?? error.errors.$2;
      if (cause == null) rethrow;
      Error.throwWithStackTrace(cause.error, cause.stackTrace);
    }
    final byProperty = {for (final entry in addresses) entry.$1: entry.$2};
    return [
      for (final lease in leases)
        lease.withAddress(byProperty[lease.propertyId]),
    ];
  }

  Future<DateTime> leaseStart(String organization, String leaseId) async =>
      Json.day(
        Json.data(
          await _api.get(
            '${_org(organization)}/leases/${PathIds.uuid(leaseId)}',
          ),
          'bail',
        ),
        'starts_on',
      );

  Future<InspectionCatalogs> catalogs(String organization) async {
    final both = await Future.wait([
      catalog(organization, CatalogKind.zone),
      catalog(organization, CatalogKind.type),
    ]);
    return InspectionCatalogs(zones: both[0], types: both[1]);
  }

  Future<List<CatalogEntry>> catalog(
    String organization,
    CatalogKind kind,
  ) async => [
    for (final entry in Json.dataList(
      await _api.get('${_org(organization)}/${kind.path}'),
      kind.path,
    ))
      CatalogEntry.fromJson(Json.object(entry, 'entrée')),
  ];

  Future<CatalogEntry> createEntry(
    String organization,
    CatalogKind kind,
    String name, {
    int? floor,
  }) async => CatalogEntry.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/${kind.path}',
        body: {'name': name, 'floor': ?floor},
      ),
      'entrée',
    ),
  );

  Future<CatalogEntry> updateEntry(
    String organization,
    CatalogKind kind,
    String id,
    String name, {
    int? floor,
  }) async => CatalogEntry.fromJson(
    Json.data(
      await _api.patch(
        '${_org(organization)}/${kind.path}/${PathIds.segment(id)}',
        body: {'name': name, 'floor': ?floor},
      ),
      'entrée',
    ),
  );

  Future<void> deleteEntry(
    String organization,
    CatalogKind kind,
    String id,
  ) async {
    await _api.delete(
      '${_org(organization)}/${kind.path}/${PathIds.segment(id)}',
    );
  }

  (String, Address) _propertyAddress(Map<String, Object?> json) =>
      (Json.string(json, 'id'), Address.fromJson(Json.child(json, 'address')));

  Future<List<T>> _all<T>(
    String organization,
    String path,
    T Function(Map<String, Object?> entry) read,
  ) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}$path',
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      path,
      read,
    ),
  );

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}

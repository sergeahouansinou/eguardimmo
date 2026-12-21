import '../../../../core/services/api_client.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../models/agency_intervention.dart';
import '../models/supplier_invoice.dart';
import '../models/supplier_profile.dart';
import '../models/trade_term.dart';

/// Prestataires de l'agence (profils de travail). L'identité et les
/// coordonnées viennent de l'annuaire (`SupplierPartiesService`).
class const SuppliersService(final ApiClient _api) {
  static const invoiceScanLimit = 25;
  static const _billable = {
    InterventionStatus.completed,
    InterventionStatus.invoiced,
    InterventionStatus.closed,
  };

  Future<List<SupplierProfile>> list(
    String organization, {
    SupplierStatus? status,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}/suppliers',
        query: {
          'status': ?status?.key,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'prestataires',
      SupplierProfile.fromJson,
    ),
  );

  Future<SupplierProfile> supplier(String organization, String id) async =>
      SupplierProfile.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/suppliers/${PathIds.uuid(id)}'),
          'prestataire',
        ),
      );

  Future<SupplierProfile> create(
    String organization,
    String partyId,
    SupplierInput input,
  ) async => SupplierProfile.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/suppliers',
        body: {'party_id': PathIds.uuid(partyId), ...input.toBody()},
      ),
      'prestataire',
    ),
  );

  Future<SupplierProfile> update(
    String organization,
    String id,
    SupplierInput input,
  ) async => SupplierProfile.fromJson(
    Json.data(
      await _api.patch(
        '${_org(organization)}/suppliers/${PathIds.uuid(id)}',
        body: input.toBody(),
      ),
      'prestataire',
    ),
  );

  Future<SupplierProfile> changeStatus(
    String organization,
    String id,
    SupplierAction action,
  ) async => SupplierProfile.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/suppliers/${PathIds.uuid(id)}/${action.path}',
      ),
      'prestataire',
    ),
  );

  Future<List<TradeTerm>> tradeTerms(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/catalog/vocabularies/intervention_nature/terms',
      ),
      'métiers',
    ))
      TradeTerm.fromJson(Json.object(entry, 'métier')),
  ];

  Future<List<AgencyIntervention>> interventions(
    String organization,
    String partyId,
  ) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}/interventions',
        query: {
          'supplier_party_id': PathIds.uuid(partyId),
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'interventions',
      AgencyIntervention.fromJson,
    ),
  );

  /// Les factures n'ont pas de liste : elles sont lues dans la fiche de chaque
  /// intervention facturable, les plus récentes d'abord, [invoiceScanLimit] au
  /// plus. Une fiche illisible est comptée, jamais ignorée sans trace.
  Future<SupplierInvoices> invoices(
    String organization,
    List<AgencyIntervention> interventions,
  ) async {
    final billable = [
      for (final intervention in interventions)
        if (_billable.contains(intervention.status)) intervention,
    ];
    final scanned = billable.take(invoiceScanLimit).toList();
    final outcomes = await Future.wait([
      for (final intervention in scanned) _read(organization, intervention.id),
    ]);
    return SupplierInvoices(
      invoices: [for (final outcome in outcomes) ...?outcome],
      examined: outcomes.where((outcome) => outcome != null).length,
      unreadable: outcomes.where((outcome) => outcome == null).length,
      notExamined: billable.length - scanned.length,
    );
  }

  Future<List<SupplierInvoice>?> _read(String organization, String id) async {
    try {
      return SupplierInvoice.fromIntervention(
        Json.data(
          await _api.get(
            '${_org(organization)}/interventions/${PathIds.uuid(id)}',
          ),
          'intervention',
        ),
      );
    } on ApiException catch (error) {
      if (error.isUnauthorized || error.cancelled) rethrow;
      return null;
    }
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}

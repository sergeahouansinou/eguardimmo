import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/opening_lease.dart';

typedef OpeningReceipt = ({String? installmentId});

/// Reprise du solde d'un bail à son arrivée dans l'application. L'écriture
/// vise `POST /rent/leases/{bail}/opening-balance`, route que le serveur ne
/// propose pas encore : son absence remonte comme une erreur, jamais comme
/// un succès.
class OpeningBalanceService(final ApiClient _api) {
  static const existsCode = 'opening_balance_exists';

  Future<OpeningLease> lease(String organization, String leaseId) async {
    final data = Json.data(
      await _api.get('${_base(organization)}/leases/${PathIds.uuid(leaseId)}'),
      'bail',
    );
    return OpeningLease.fromJson(data, city: await _city(organization, data));
  }

  Future<String?> _city(String organization, Map<String, Object?> lease) async {
    final unit = Json.childOrNull(lease, 'main_unit');
    final property = unit == null ? null : Json.child(unit, 'property');
    if (property == null) return null;
    try {
      final data = Json.data(
        await _api.get(
          '${_base(organization)}/properties/${PathIds.uuid(Json.string(property, 'id'))}',
        ),
        'bien',
      );
      return Json.stringOrNull(Json.child(data, 'address'), 'city');
    } on ApiException catch (error) {
      if (error.isForbidden || error.isNotFound) return null;
      rethrow;
    }
  }

  Future<OpeningReceipt> save(
    String organization,
    String leaseId, {
    required String clientId,
    required int totalMinor,
    required int paidMinor,
    required DateTime migratedOn,
    required String source,
    required String note,
  }) async {
    final data = Json.data(
      await _api.post(
        '${_base(organization)}/rent/leases/${PathIds.uuid(leaseId)}/opening-balance',
        body: {
          'client_id': clientId,
          'total_minor': totalMinor,
          'paid_minor': paidMinor,
          'migrated_on': Formatters.isoDate(migratedOn),
          if (source.trim().isNotEmpty) 'source': source.trim(),
          if (note.trim().isNotEmpty) 'note': note.trim(),
        },
      ),
      'solde d’ouverture',
    );
    return (installmentId: Json.stringOrNull(data, 'installment_id'));
  }

  String _base(String organization) => '/org/${PathIds.segment(organization)}';
}

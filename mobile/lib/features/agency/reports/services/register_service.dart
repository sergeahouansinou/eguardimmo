import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/register_contact.dart';
import '../models/register_document.dart';
import '../models/register_insurance.dart';
import '../models/register_notice.dart';
import '../models/register_page.dart';

/// Registres de l'agence en lecture seule : annuaire, assurances, préavis et
/// bibliothèque. Le serveur pagine (100 lignes au plus par page) ; chaque
/// appel lit une page et la suite se demande explicitement.
class const RegisterService(final ApiClient _api) {
  static const pageSize = 100;

  Future<RegisterPage<RegisterContact>> contacts(
    String organization, {
    required int page,
    bool archived = false,
  }) async => RegisterPage.parse(
    await _api.get(
      '${_base(organization)}/contacts',
      query: {
        'page': page,
        'per_page': pageSize,
        if (archived) 'status': 'archived',
      },
    ),
    'contacts',
    RegisterContact.fromJson,
  );

  Future<RegisterPage<RegisterInsurance>> insurances(
    String organization, {
    required int page,
  }) async => RegisterPage.parse(
    await _api.get(
      '${_base(organization)}/insurances',
      query: {'page': page, 'per_page': pageSize, 'view': 'all'},
    ),
    'assurances',
    RegisterInsurance.fromJson,
  );

  Future<RegisterInsuranceSummary> insuranceSummary(
    String organization,
  ) async => RegisterInsuranceSummary.fromJson(
    Json.data(
      await _api.get('${_base(organization)}/insurances/summary'),
      'synthèse des assurances',
    ),
  );

  Future<RegisterPage<RegisterNotice>> notices(
    String organization, {
    required int page,
  }) async => RegisterPage.parse(
    await _api.get(
      '${_base(organization)}/notices',
      query: {'page': page, 'per_page': pageSize, 'view': 'all'},
    ),
    'préavis',
    RegisterNotice.fromJson,
  );

  Future<RegisterPage<RegisterDocument>> documents(
    String organization, {
    required int page,
    bool archived = false,
  }) async => RegisterPage.parse(
    await _api.get(
      '${_base(organization)}/documents',
      query: {
        'page': page,
        'per_page': pageSize,
        if (archived) 'view': 'archived',
      },
    ),
    'documents',
    RegisterDocument.fromJson,
  );

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/reporting';
}

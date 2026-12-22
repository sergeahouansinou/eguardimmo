import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/contract_input.dart';
import '../models/supplier_contract.dart';

/// Contrats fournisseur de l'agence (module Maintenance). Le statut, la
/// référence et l'alerte d'expiration sont ceux du serveur.
class const ContractsService(final ApiClient _api) {
  Future<List<SupplierContract>> list(
    String organization, {
    String? supplierId,
    ContractStatus? status,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        _base(organization),
        query: {
          'supplier_id': ?supplierId == null ? null : PathIds.uuid(supplierId),
          'status': ?status?.key,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'contrats',
      SupplierContract.fromJson,
    ),
  );

  Future<SupplierContract> detail(String organization, String id) async =>
      _read(await _api.get('${_base(organization)}/${PathIds.uuid(id)}'));

  Future<SupplierContract> create(
    String organization,
    String supplierId,
    ContractInput input, {
    String? renewsContractId,
  }) async => _read(
    await _api.post(
      _base(organization),
      body: {
        'supplier_profile_id': PathIds.uuid(supplierId),
        'renews_contract_id': ?renewsContractId == null
            ? null
            : PathIds.uuid(renewsContractId),
        ...input.toBody(),
      },
    ),
  );

  Future<SupplierContract> update(
    String organization,
    SupplierContract contract,
    ContractInput input,
  ) async => _read(
    await _api.patch(
      '${_base(organization)}/${PathIds.uuid(contract.id)}',
      body: input.toBody(lockVersion: contract.lockVersion),
    ),
  );

  Future<SupplierContract> activate(String organization, String id) =>
      _transition(organization, id, 'activate');

  Future<SupplierContract> terminate(String organization, String id) =>
      _transition(organization, id, 'terminate');

  Future<void> delete(String organization, String id) async {
    await _api.delete('${_base(organization)}/${PathIds.uuid(id)}');
  }

  Future<SupplierContract> attachDocument(
    String organization,
    String id,
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
  }) async => _read(
    await _api.post(
      '${_base(organization)}/${PathIds.uuid(id)}/document',
      body: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: DioMediaType.parse(mimeType),
        ),
      }),
    ),
  );

  Future<SupplierContract> _transition(
    String organization,
    String id,
    String action,
  ) async => _read(
    await _api.post('${_base(organization)}/${PathIds.uuid(id)}/$action'),
  );

  SupplierContract _read(Object? body) =>
      SupplierContract.fromJson(Json.data(body, 'contrat'));

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/supplier-contracts';
}

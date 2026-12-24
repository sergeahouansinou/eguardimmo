import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/features/agency/contracts/services/contracts_service.dart';
import 'package:eguardimmo/features/agency/contracts/viewmodels/contract_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/housekeeping/services/housekeeping_lookup_service.dart';
import 'package:eguardimmo/features/agency/maintenance/services/maintenance_catalog_service.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_profile.dart';
import 'package:eguardimmo/features/agency/suppliers/services/suppliers_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../suppliers/suppliers_api.dart';

final _pdf = (
  bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31]),
  name: 'contrat.pdf',
  mimeType: 'application/pdf',
);

Future<(ContractFormViewModel, FakeApiClient)> _build(
  SuppliersApi server,
) async {
  final api = FakeApiClient(server.call);
  final viewModel = ContractFormViewModel(
    ContractsService(api),
    SuppliersService(api),
    HousekeepingLookupService(api),
    MaintenanceCatalogService(api),
    agencyOrgId,
  );
  await viewModel.load();
  final supplier = SupplierProfile.fromJson(
    apiObject('agency/suppliers/supplier')['data']! as Map<String, Object?>,
  );
  viewModel
    ..pickSupplier(supplier)
    ..setTitle('Contrôle électrique')
    ..setAmount('640')
    ..setStart('01/01/2027');
  return (viewModel, api);
}

void main() {
  test(
    'document joint après la création : POST multipart sur le contrat créé',
    () async {
      final (viewModel, api) = await _build(SuppliersApi());
      viewModel.setDocument(_pdf);
      final result = await viewModel.submit();
      expect(result, isA<WriteDone>());
      final writes = api.calls.where((call) => call.method == 'POST').toList();
      expect(writes.map((call) => call.path), [
        endsWith('/supplier-contracts'),
        endsWith('/supplier-contracts/$draftContractId/document'),
      ]);
      final form = writes.last.body! as FormData;
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'contrat.pdf');
      expect(viewModel.attachmentError, isNull);
      expect(viewModel.saved?.document?.name, 'controle-electrique-2027.pdf');
    },
  );

  test('pièce jointe refusée : brouillon créé et message explicite', () async {
    final server = SuppliersApi()
      ..script['POST /supplier-contracts/$draftContractId/document'] = [
        apiProblem('agency/contracts/problem_document_invalid', status: 422),
      ];
    final (viewModel, api) = await _build(server);
    viewModel.setDocument(_pdf);
    final result = await viewModel.submit();
    expect(result, isA<WriteDone>());
    expect(viewModel.saved?.id, draftContractId);
    expect(
      viewModel.attachmentError,
      startsWith(ContractFormViewModel.attachmentFailed),
    );
    expect(api.calls.where((call) => call.method == 'POST'), hasLength(2));
  });

  test('double envoi simultané : une seule écriture', () async {
    final (viewModel, api) = await _build(SuppliersApi());
    final first = viewModel.submit();
    final second = viewModel.submit();
    expect(await first, isA<WriteDone>());
    expect(await second, isA<WriteIgnored>());
    expect(api.calls.where((call) => call.method == 'POST'), hasLength(1));
  });
}

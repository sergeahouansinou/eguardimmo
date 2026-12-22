import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../contracts/services/contracts_service.dart';
import '../../models/agency_intervention.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../models/supplier_detail.dart';
import '../models/supplier_invoice.dart';
import '../models/supplier_profile.dart';
import '../services/supplier_parties_service.dart';
import '../services/suppliers_service.dart';

class SupplierDetailViewModel(
  final SuppliersService _service,
  final SupplierPartiesService _parties,
  final ContractsService _contracts,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<SupplierDetail>
    with IdempotentWrites<SupplierDetail> {
  @override
  Future<SupplierDetail> fetch() async {
    final profile = await _service.supplier(organization, id);
    final (terms, contact, interventions, contracts) = await (
      _service.tradeTerms(organization),
      _section(() => _parties.party(organization, profile.partyId)),
      _section(() => _service.interventions(organization, profile.partyId)),
      _section(() => _contracts.list(organization, supplierId: profile.id)),
    ).read;
    final invoices = await _invoices(interventions);
    return SupplierDetail(
      profile: profile,
      terms: terms,
      contact: contact,
      interventions: interventions,
      invoices: invoices,
      contracts: contracts,
    );
  }

  Future<SupplierSection<T>> _section<T>(Future<T> Function() read) async {
    try {
      return SupplierSection(data: await read());
    } on ApiException catch (error) {
      if (error.isUnauthorized || error.cancelled) rethrow;
      return SupplierSection(error: error.message);
    }
  }

  Future<SupplierSection<SupplierInvoices>> _invoices(
    SupplierSection<List<AgencyIntervention>> interventions,
  ) async {
    final list = interventions.data;
    if (list == null) return SupplierSection(error: interventions.error);
    return _section(() => _service.invoices(organization, list));
  }

  Future<WriteResult> changeStatus(SupplierAction action) async {
    final detail = state.dataOrNull;
    if (detail == null) return const WriteIgnored();
    final result = await write('${action.path}|${detail.profile.lockVersion}', (
      _,
    ) async {
      final next = await _service.changeStatus(organization, id, action);
      replaceData(detail.withProfile(next));
    });
    if (result is WriteRefused && result.status == 409) await load();
    return result;
  }
}

import '../../../../core/state/async_view_model.dart';
import '../../contracts/models/supplier_contract.dart';
import '../../contracts/services/contracts_service.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../models/supplier_profile.dart';
import '../models/suppliers_home.dart';
import '../services/suppliers_service.dart';

class SuppliersViewModel(
  final SuppliersService _suppliers,
  final ContractsService _contracts,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<SuppliersHome> {
  SuppliersTab _tab = SuppliersTab.suppliers;
  SupplierFilter _supplierFilter = SupplierFilter.all;
  ContractFilter _contractFilter = ContractFilter.all;
  String _query = '';

  SuppliersTab get tab => _tab;
  SupplierFilter get supplierFilter => _supplierFilter;
  ContractFilter get contractFilter => _contractFilter;
  String get query => _query;

  @override
  Future<SuppliersHome> fetch() async {
    final (suppliers, contracts, terms) = await (
      _suppliers.list(organization),
      _contracts.list(organization),
      _suppliers.tradeTerms(organization),
    ).read;
    return SuppliersHome(
      suppliers: suppliers,
      contracts: contracts,
      terms: terms,
    );
  }

  List<SupplierProfile> suppliers(SuppliersHome home) =>
      home.visibleSuppliers(_supplierFilter, _query);

  List<SupplierContract> contracts(SuppliersHome home) =>
      home.visibleContracts(_contractFilter, _query);

  void selectTab(SuppliersTab value) {
    if (value == _tab) return;
    _tab = value;
    _query = '';
    notifySafely();
  }

  void selectSupplierFilter(SupplierFilter value) {
    if (value == _supplierFilter) return;
    _supplierFilter = value;
    notifySafely();
  }

  void selectContractFilter(ContractFilter value) {
    if (value == _contractFilter) return;
    _contractFilter = value;
    notifySafely();
  }

  void search(String value) {
    if (value == _query) return;
    _query = value;
    notifySafely();
  }
}

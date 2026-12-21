import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/load_state.dart';
import '../models/supplier_directory.dart';
import '../models/supplier_profile.dart';
import '../models/trade_term.dart';
import '../services/suppliers_service.dart';
import 'parallel_reads.dart';

enum SupplierFilter(final String label, final SupplierStatus? status) {
  all('Tous', null),
  active('Actifs', SupplierStatus.active),
  suspended('Suspendus', SupplierStatus.suspended),
  archived('Archivés', SupplierStatus.archived),
}

class SuppliersViewModel(
  final SuppliersService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<SupplierDirectory> {
  SupplierFilter _filter = SupplierFilter.all;
  String? _tradeId;
  List<TradeTerm>? _terms;

  SupplierFilter get filter => _filter;

  String? get tradeId => _tradeId;

  LoadState<List<SupplierRow>> get rows =>
      state.map((directory) => directory.rows(tradeId: _tradeId));

  Future<void> select(SupplierFilter filter) {
    if (filter == _filter) return Future.value();
    _filter = filter;
    return load(keepPrevious: false);
  }

  void selectTrade(String? id) {
    if (id == _tradeId) return;
    _tradeId = id;
    notifySafely();
  }

  Future<List<TradeTerm>> _loadTerms() async =>
      _terms ??= await _service.tradeTerms(organization);

  @override
  Future<SupplierDirectory> fetch() async {
    final (profiles, terms) = await readBoth(
      _service.list(organization, status: _filter.status),
      _loadTerms(),
    );
    final directory = SupplierDirectory(profiles: profiles, terms: terms);
    if (_tradeId != null &&
        !directory.usedTrades.any((term) => term.id == _tradeId)) {
      _tradeId = null;
    }
    return directory;
  }
}

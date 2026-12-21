import '../../../../core/display/list_display_options.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/supplier_profile.dart';
import '../services/suppliers_service.dart';

class SupplierPickerViewModel(
  final SuppliersService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<SupplierProfile>> {
  static const pageSize = 20;

  String _query = '';
  int _shown = pageSize;

  String get query => _query;

  @override
  Future<List<SupplierProfile>> fetch() =>
      _service.list(organization, status: SupplierStatus.active);

  void search(String query) {
    _query = query;
    _shown = pageSize;
    notifySafely();
  }

  void showMore() {
    _shown += pageSize;
    notifySafely();
  }

  List<SupplierProfile> get matches => [
    for (final profile in state.dataOrNull ?? const <SupplierProfile>[])
      if (ListDisplaySpec.fold(profile.name)
          .contains(ListDisplaySpec.fold(_query.trim())))
        profile,
  ];

  List<SupplierProfile> get visible => matches.take(_shown).toList();

  bool get hasMore => matches.length > _shown;
}

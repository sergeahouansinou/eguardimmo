import 'dart:async';

import '../../../../core/state/async_view_model.dart';
import '../../tenants/models/tenant_summary.dart';
import '../../tenants/services/tenants_service.dart';

/// Recherche d'un locataire par nom : au moins deux caractères, lancée après
/// une courte pause de frappe.
class TenantSearchViewModel(
  final TenantsService _tenants,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<PartySummary>> {
  static const minLength = 2;
  static const _pause = Duration(milliseconds: 300);

  String _query = '';
  Timer? _timer;

  String get query => _query;

  bool get ready => _query.trim().length >= minLength;

  void search(String text) {
    _query = text;
    _timer?.cancel();
    if (!ready) {
      replaceData(const []);
      return;
    }
    notifySafely();
    _timer = Timer(_pause, () => load(keepPrevious: false));
  }

  @override
  Future<List<PartySummary>> fetch() async => [
    for (final party in await _tenants.search(organization, _query))
      if (!party.isAnonymized && party.archivedAt == null) party,
  ];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

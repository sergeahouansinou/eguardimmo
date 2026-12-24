import '../../../../core/display/list_display_options.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../recovery/models/recovery_enums.dart';
import '../../recovery/services/recovery_service.dart';
import '../models/tenant_summary.dart';
import '../services/tenants_service.dart';

enum TenantFilter(final String label, final TenantStanding? standing) {
  all('Tous', null),
  overdue('En retard', TenantStanding.overdue),
  upToDate('À jour', TenantStanding.upToDate),
  noLease('Sans bail', TenantStanding.noLease),
}

class TenantsViewModel(
  final TenantsService _service,
  final RecoveryService _recovery,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<TenantSummary>>
    with IdempotentWrites<List<TenantSummary>> {
  TenantFilter _filter = TenantFilter.all;
  String _query = '';
  String? _expandedId;
  final Map<String, ReminderOutcome> _reminders = {};

  TenantFilter get filter => _filter;
  String get query => _query;
  String? get expandedId => _expandedId;

  String currency = 'EUR';

  @override
  Future<List<TenantSummary>> fetch() async {
    currency = await _service.currency(organization);
    final debtors = await _recovery.debtorsByParty(organization);
    final tenants = await _service.list(organization, debtors);
    return [
      for (final tenant in tenants)
        if (!tenant.isArchived) tenant,
    ];
  }

  List<TenantSummary> get all => state.dataOrNull ?? const [];

  int count(TenantFilter filter) => filter.standing == null
      ? all.length
      : all.where((t) => t.standing == filter.standing).length;

  int get lateCount => count(TenantFilter.overdue);

  List<TenantSummary> get visible {
    final needle = _fold(_query);
    return [
      for (final tenant in all)
        if ((_filter.standing == null || tenant.standing == _filter.standing) &&
            (needle.isEmpty ||
                _fold('${tenant.name} ${tenant.subtitle}').contains(needle)))
          tenant,
    ];
  }

  void setFilter(TenantFilter value) {
    _filter = value;
    _expandedId = null;
    notifySafely();
  }

  void search(String value) {
    _query = value;
    notifySafely();
  }

  void toggle(String id) {
    _expandedId = _expandedId == id ? null : id;
    notifySafely();
  }

  bool reminded(String id) => _reminders[id]?.sent ?? false;

  ReminderOutcome? lastOutcome;

  Future<WriteResult> remind(TenantSummary tenant) {
    lastOutcome = null;
    final lease = tenant.leaseId;
    if (lease == null) {
      return Future.value(
        const WriteRefused('Ce locataire n’a pas de bail à relancer.'),
      );
    }
    return write('remind|$lease|${tenant.id}', (key) async {
      final results = await _recovery.sendReminders(organization, [
        ReminderTarget(leaseId: lease, partyId: tenant.id),
      ], idempotencyKey: key);
      final outcome = results.firstOrNull?.outcome;
      lastOutcome = outcome;
      if (outcome != null) _reminders[tenant.id] = outcome;
    });
  }

  static String _fold(String text) => ListDisplaySpec.fold(text);
}

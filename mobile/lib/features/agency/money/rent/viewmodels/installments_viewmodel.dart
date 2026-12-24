import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/installment_query.dart';
import '../models/rent_batches.dart';
import '../models/rent_rows.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';
import 'directory_loading.dart';

class InstallmentsViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization, {
  final DateTime Function() _clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<InstallmentsData>
    with IdempotentWrites<InstallmentsData> {
  InstallmentsTab _tab = InstallmentsTab.ordinary;
  QuickStatus _status = QuickStatus.all;
  SeriesFilter _seriesFilter = SeriesFilter.all;
  InstallmentFilters _filters = InstallmentFilters.defaults;
  String _query = '';
  GenerationReport? _generation;

  InstallmentsTab get tab => _tab;
  QuickStatus get status => _status;
  SeriesFilter get seriesFilter => _seriesFilter;
  InstallmentFilters get filters => _filters;
  GenerationReport? get generation => _generation;
  int get activeFilters => _filters.active;

  Future<void> selectTab(InstallmentsTab tab) {
    if (tab == _tab) return Future.value();
    _tab = tab;
    return load(keepPrevious: false);
  }

  Future<void> selectStatus(QuickStatus status) {
    if (status == _status) return Future.value();
    _status = status;
    return load(keepPrevious: false);
  }

  void selectSeries(SeriesFilter filter) {
    _seriesFilter = filter;
    notifySafely();
  }

  void setQuery(String value) {
    _query = value.trim().toLowerCase();
    notifySafely();
  }

  Future<void> applyFilters(InstallmentFilters filters) {
    final reload = filters.from != _filters.from || filters.to != _filters.to;
    _filters = filters;
    if (reload) return load(keepPrevious: false);
    notifySafely();
    return Future.value();
  }

  List<InstallmentRow> get visibleRows {
    final data = state.dataOrNull;
    if (data == null) return const [];
    return [
      for (final row in data.rows)
        if (_filters.accepts(row.installment) && _matches(row)) row,
    ]..sort(_filters.compare);
  }

  List<SeriesRow> get visibleSeries {
    final data = state.dataOrNull;
    if (data == null) return const [];
    return [
      for (final row in data.series)
        if (switch (_seriesFilter) {
              SeriesFilter.all => true,
              SeriesFilter.running => !row.stopped,
              SeriesFilter.stopped => row.stopped,
            } &&
            _matchesSeries(row))
          row,
    ];
  }

  InstallmentTotals? get totals => InstallmentTotals.of(visibleRows);

  bool _matches(InstallmentRow row) {
    if (_query.isEmpty) return true;
    final item = row.installment;
    return [
      row.tenant,
      row.unit,
      item.leaseReference,
      item.notice?.number,
      item.receipt?.number,
    ].any((text) => text != null && text.toLowerCase().contains(_query));
  }

  bool _matchesSeries(SeriesRow row) {
    if (_query.isEmpty) return true;
    return [
      row.lease.tenantLabel,
      row.lease.unitLabel,
      row.lease.reference,
    ].any((text) => text != null && text.toLowerCase().contains(_query));
  }

  @override
  Future<InstallmentsData> fetch() async {
    final directory = readDirectory(_read, organization);
    final ordinary = _tab == InstallmentsTab.ordinary;
    final read = await _read.installments(
      organization,
      status: ordinary ? _status.status : null,
      overdue: ordinary && _status.overdue,
      dueFrom: ordinary ? _filters.from : null,
      dueTo: ordinary ? _filters.to : null,
    );
    final names = await directory;
    final today = _clock();
    return InstallmentsData(
      rows: [
        for (final item in read.items) InstallmentRow.of(item, names.directory),
      ],
      series: ordinary
          ? const []
          : buildSeries(
              names.directory.byId.values,
              read.items,
              DateTime(today.year, today.month, today.day),
            ),
      truncated: read.truncated,
      directoryFailed: names.failed,
    );
  }

  Future<WriteResult> issueNotice(String installmentId) => _then(
    'issue|$installmentId',
    (key) =>
        _writes.issueNotice(organization, installmentId, idempotencyKey: key),
  );

  Future<WriteResult> cancel(String installmentId, String reason) => _then(
    'cancel|$installmentId|$reason',
    (key) => _writes.cancelInstallment(
      organization,
      installmentId,
      reason,
      idempotencyKey: key,
    ),
  );

  Future<WriteResult> generate(String leaseId) async {
    _generation = null;
    final result = await write('generate|$leaseId', (key) async {
      _generation = await _writes.generateInstallments(
        organization,
        leaseId,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> _then(
    String fingerprint,
    Future<Object?> Function(String key) send,
  ) async {
    final result = await write(fingerprint, (key) async {
      await send(key);
    });
    if (result is WriteDone) await load();
    return result;
  }
}

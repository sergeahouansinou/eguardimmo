import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/installment.dart';
import '../models/online_payment_row.dart';
import '../models/payment_query.dart';
import '../models/rent_payment.dart';
import '../models/rent_rows.dart';
import '../services/online_read_service.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';
import '../widgets/rent_text.dart';
import 'directory_loading.dart';

class PaymentsViewModel(
  final RentReadService _read,
  final OnlineReadService _online,
  final RentWriteService _writes,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<PaymentsData> with IdempotentWrites<PaymentsData> {
  PaymentsTab _tab = PaymentsTab.manual;
  PaymentFilters _filters = PaymentFilters.defaults;
  OnlineFilter _onlineFilter = OnlineFilter.all;
  String _query = '';

  PaymentsTab get tab => _tab;
  PaymentFilters get filters => _filters;
  OnlineFilter get onlineFilter => _onlineFilter;

  Future<void> selectTab(PaymentsTab tab) {
    if (tab == _tab) return Future.value();
    _tab = tab;
    return load(keepPrevious: false);
  }

  Future<void> applyFilters(PaymentFilters filters) {
    final reload = filters.status != _filters.status;
    _filters = filters;
    if (reload) return load(keepPrevious: false);
    notifySafely();
    return Future.value();
  }

  void selectOnline(OnlineFilter filter) {
    _onlineFilter = filter;
    notifySafely();
  }

  void setQuery(String value) {
    _query = value.trim().toLowerCase();
    notifySafely();
  }

  List<PaymentListRow> get visibleManual {
    final data = state.dataOrNull;
    if (data == null) return const [];
    return [
      for (final row in data.manual)
        if (_filters.accepts(row) && _matchesManual(row)) row,
    ]..sort(_filters.compare);
  }

  List<OnlinePaymentRow> get visibleOnline {
    final data = state.dataOrNull;
    if (data == null) return const [];
    return [
      for (final row in data.online)
        if ((_onlineFilter.status == null ||
                row.status == _onlineFilter.status) &&
            _matchesOnline(row))
          row,
    ];
  }

  PaymentSum? get manualSum => PaymentSum.of([
    for (final row in visibleManual)
      if (!row.row.payment.isCancelled) row.row.payment.amount,
  ]);

  PaymentSum? get onlineSum => PaymentSum.of([
    for (final row in visibleOnline)
      if (row.status == OnlineStatus.succeeded) row.amount,
  ]);

  bool _matchesManual(PaymentListRow row) {
    if (_query.isEmpty) return true;
    return [
      row.row.payment.reference,
      row.row.tenant,
      row.row.unit,
    ].any((text) => text != null && text.toLowerCase().contains(_query));
  }

  bool _matchesOnline(OnlinePaymentRow row) {
    if (_query.isEmpty) return true;
    return [
      row.leaseReference,
      row.tenantName,
      row.unitLabel,
    ].any((text) => text != null && text.toLowerCase().contains(_query));
  }

  @override
  Future<PaymentsData> fetch() async {
    if (_tab == PaymentsTab.online) {
      final read = await _online.payments(organization);
      return PaymentsData(
        manual: const [],
        online: read.rows,
        truncated: read.truncated,
        directoryFailed: false,
      );
    }
    final directory = readDirectory(_read, organization);
    final installments = _read.installments(organization);
    directory.ignore();
    installments.ignore();
    final payments = await _read.payments(
      organization,
      status: _filters.status.status,
    );
    final names = await directory;
    final periods = {
      for (final item in (await installments).items) item.id: _label(item),
    };
    return PaymentsData(
      manual: [
        for (final payment in payments.items)
          _row(PaymentRow.of(payment, names.directory), periods),
      ],
      online: const [],
      truncated: payments.truncated,
      directoryFailed: names.failed,
    );
  }

  static String _label(Installment item) =>
      RentText.period(item.periodStart, item.periodEnd);

  static PaymentListRow _row(PaymentRow row, Map<String, String> periods) {
    final labels = [
      for (final allocation in row.payment.allocations)
        periods[allocation.installmentId] ?? 'Échéance',
    ];
    return PaymentListRow(
      row: row,
      imputation: labels.isEmpty
          ? (row.payment.isCancelled ? '—' : 'Avance sur le bail')
          : labels.join(', '),
      installmentId: row.payment.allocations.length == 1
          ? row.payment.allocations.first.installmentId
          : null,
    );
  }

  Future<WriteResult> cancel(RentPayment payment, String reason) async {
    final result = await write('cancel|${payment.id}|$reason', (key) async {
      await _writes.cancelPayment(
        organization,
        payment.id,
        reason,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }
}

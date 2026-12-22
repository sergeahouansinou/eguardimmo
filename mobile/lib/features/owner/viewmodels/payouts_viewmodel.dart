import '../../../core/models/money.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/state/idempotent_writes.dart';
import '../models/payout_account.dart';
import '../models/payout_entry.dart';
import '../services/owner_finance_service.dart';

enum PayoutFilter(final String label, final PayoutPhase? phase) {
  all('Tous', null),
  pending('En cours', PayoutPhase.pending),
  paid('Versés', PayoutPhase.paid),
  returned('Retournés', PayoutPhase.returned),
}

typedef OwnerReauth = Future<void> Function(Future<void> Function() action);

class PayoutsViewModel(
  final OwnerFinanceService _service,
  final String agencyId,
  final String accessId, {
  super.logger,
}) extends AsyncViewModel<PayoutsBoard> with IdempotentWrites<PayoutsBoard> {
  PayoutFilter _filter = PayoutFilter.all;
  String? _createdRequestId;

  PayoutFilter get filter => _filter;

  PayoutsBoard? get board => state.dataOrNull;

  void setFilter(PayoutFilter value) {
    _filter = value;
    notifySafely();
  }

  List<PayoutEntry> get visible => [
    for (final entry in board?.entries ?? const <PayoutEntry>[])
      if (_filter.phase == null || entry.phase == _filter.phase) entry,
  ];

  int countOf(PayoutFilter filter) => [
    for (final entry in board?.entries ?? const <PayoutEntry>[])
      if (filter.phase == null || entry.phase == filter.phase) entry,
  ].length;

  List<PayoutEntry> get paid => [
    for (final entry in board?.entries ?? const <PayoutEntry>[])
      if (entry.phase == PayoutPhase.paid) entry,
  ];

  Money? get totalPaid {
    final entries = paid;
    if (entries.isEmpty) return null;
    return Money(
      entries.fold(0, (total, entry) => total + entry.amount.minor),
      entries.first.amount.currency,
    );
  }

  String? get requestId => _createdRequestId ?? board?.account?.liveRequest?.id;

  Future<WriteResult> requestChange(
    PayoutAccountInput input,
    OwnerReauth reauth,
  ) => write(
    'request|${input.fingerprint}',
    (key) => reauth(() async {
      final created = await _service.requestAccountChange(
        accessId,
        input,
        idempotencyKey: key,
      );
      _createdRequestId = created.id;
    }),
  );

  Future<WriteResult> confirm(String code) async {
    final id = requestId;
    if (id == null) return const WriteIgnored();
    final result = await write(
      'confirm|$id|$code',
      (key) => _service.confirmAccountRequest(id, code, idempotencyKey: key),
    );
    if (result is WriteDone) {
      _createdRequestId = null;
      await load();
    }
    return result;
  }

  Future<WriteResult> withdraw() async {
    final id = requestId;
    if (id == null) return const WriteDone();
    final result = await write('withdraw|$id', (_) async {
      await _service.withdrawAccountRequest(id);
    });
    if (result is WriteDone) _createdRequestId = null;
    return result;
  }

  @override
  Future<PayoutsBoard> fetch() => _service.payoutsBoard(agencyId, accessId);
}
